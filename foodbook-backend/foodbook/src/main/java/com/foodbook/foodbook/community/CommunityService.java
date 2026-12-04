package com.foodbook.foodbook.community;

import com.foodbook.foodbook.common.BadRequestException;
import com.foodbook.foodbook.common.ForbiddenException;
import com.foodbook.foodbook.common.NotFoundException;
import com.foodbook.foodbook.community.CommunityDtos.*;
import com.foodbook.foodbook.place.Geo;
import com.foodbook.foodbook.place.Place;
import com.foodbook.foodbook.place.PlaceDtos.PlaceCard;
import com.foodbook.foodbook.place.PlaceRepository;
import com.foodbook.foodbook.security.CurrentUserService;
import com.foodbook.foodbook.user.User;
import com.foodbook.foodbook.user.UserDtos.UserSummary;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Optional;

/**
 * Community questions and their chat threads. Clients post over REST and receive live updates
 * over STOMP (/ws): broadcasts are sent only after the database transaction commits.
 */
@Service
@RequiredArgsConstructor
public class CommunityService {

	public static final String TOPIC_QUESTIONS = "/topic/questions";

	private final QuestionRepository questions;
	private final MessageRepository messages;
	private final PlaceRepository places;
	private final CurrentUserService currentUser;
	private final SimpMessagingTemplate broker;

	@Transactional(readOnly = true)
	public List<QuestionView> list(Double lat, Double lng, Double radiusKm, boolean includeResolved, int limit) {
		PageRequest page = PageRequest.of(0, Math.clamp(limit, 1, 100));
		if (!Geo.validLatLng(lat, lng)) {
			return questions.findLatest(includeResolved, page).stream().map(q -> view(q, null)).toList();
		}
		double radius = Math.clamp(radiusKm == null ? 10 : radiusKm, 0.5, 100);
		Geo.Box box = Geo.boxAround(lat, lng, radius);
		// the box query may return a little more than the circle; fetch extra then filter
		return questions.findInBox(box.south(), box.north(), box.west(), box.east(), includeResolved,
						PageRequest.of(0, page.getPageSize() * 2)).stream()
				.map(q -> view(q, Geo.distanceKm(lat, lng, q.getLatitude(), q.getLongitude())))
				.filter(v -> v.distanceKm() <= radius)
				.limit(page.getPageSize())
				.toList();
	}

	@Transactional(readOnly = true)
	public QuestionView get(Long id) {
		return view(find(id), null);
	}

	@Transactional
	public QuestionView ask(QuestionRequest req) {
		User me = currentUser.get();
		Question q = questions.save(new Question(me, req.text().trim(), blankToNull(req.areaName()),
				req.latitude(), req.longitude()));
		QuestionView view = view(q, null);
		afterCommit(() -> broker.convertAndSend(TOPIC_QUESTIONS, new ChatEvent("QUESTION_CREATED", publicView(view), null)));
		return view;
	}

	@Transactional
	public QuestionView setResolved(Long id, boolean resolved) {
		Question q = own(id);
		q.setResolved(resolved);
		QuestionView view = view(q, null);
		ChatEvent event = new ChatEvent("QUESTION_UPDATED", publicView(view), null);
		afterCommit(() -> {
			broker.convertAndSend(TOPIC_QUESTIONS, event);
			broker.convertAndSend(TOPIC_QUESTIONS + "/" + id, event);
		});
		return view;
	}

	@Transactional
	public void delete(Long id) {
		questions.delete(own(id));
	}

	@Transactional(readOnly = true)
	public List<MessageView> messages(Long questionId, Long before, Long after, int limit) {
		find(questionId);
		PageRequest page = PageRequest.of(0, Math.clamp(limit, 1, 200));
		if (after != null) {
			return messages.findAfter(questionId, after, page).stream().map(CommunityService::view).toList();
		}
		List<MessageView> list = new ArrayList<>(messages.findPage(questionId, before, page).stream()
				.map(CommunityService::view).toList());
		Collections.reverse(list);
		return list;
	}

	@Transactional
	public MessageView post(Long questionId, MessageRequest req) {
		User me = currentUser.get();
		Question q = find(questionId);
		Place place = null;
		if (req.placeId() != null) {
			place = places.findById(req.placeId()).orElseThrow(() -> new BadRequestException("That place does not exist"));
		}
		Message m = messages.save(new Message(q, me, req.text().trim(), place));
		q.setMessageCount(q.getMessageCount() + 1);
		q.setLastMessageAt(m.getCreatedAt());
		MessageView view = view(m);
		QuestionView updated = publicView(view(q, null));
		afterCommit(() -> {
			broker.convertAndSend(TOPIC_QUESTIONS + "/" + questionId, new ChatEvent("MESSAGE", updated, view));
			broker.convertAndSend(TOPIC_QUESTIONS, new ChatEvent("QUESTION_UPDATED", updated, null));
		});
		return view;
	}

	// ---------------------------------------------------------------- helpers

	private Question find(Long id) {
		return questions.findById(id).orElseThrow(() -> new NotFoundException("Question not found"));
	}

	private Question own(Long id) {
		User me = currentUser.get();
		Question q = find(id);
		if (!q.getAuthor().getId().equals(me.getId())) {
			throw new ForbiddenException("This is not your question");
		}
		return q;
	}

	private QuestionView view(Question q, Double distanceKm) {
		Optional<Long> me = currentUser.currentUserId();
		return new QuestionView(q.getId(), UserSummary.of(q.getAuthor()), q.getText(), q.getAreaName(),
				q.getLatitude(), q.getLongitude(), q.isResolved(), q.getMessageCount(), q.getLastMessageAt(),
				q.getCreatedAt(), distanceKm == null ? null : Geo.round(distanceKm),
				me.isPresent() && me.get().equals(q.getAuthor().getId()));
	}

	/** Broadcasts go to everyone, so "mine" is never set in them. */
	private static QuestionView publicView(QuestionView v) {
		return new QuestionView(v.id(), v.author(), v.text(), v.areaName(), v.latitude(), v.longitude(),
				v.resolved(), v.messageCount(), v.lastMessageAt(), v.createdAt(), null, false);
	}

	private static MessageView view(Message m) {
		return new MessageView(m.getId(), m.getQuestion().getId(), UserSummary.of(m.getAuthor()), m.getText(),
				m.getPlace() == null ? null : PlaceCard.of(m.getPlace()), m.getCreatedAt());
	}

	private static void afterCommit(Runnable action) {
		if (TransactionSynchronizationManager.isSynchronizationActive()) {
			TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
				@Override
				public void afterCommit() {
					action.run();
				}
			});
		} else {
			action.run();
		}
	}

	private static String blankToNull(String s) {
		return s == null || s.isBlank() ? null : s.trim();
	}
}
