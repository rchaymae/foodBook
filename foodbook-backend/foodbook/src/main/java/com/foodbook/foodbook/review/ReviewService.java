package com.foodbook.foodbook.review;

import com.foodbook.foodbook.common.BadRequestException;
import com.foodbook.foodbook.common.ConflictException;
import com.foodbook.foodbook.common.ForbiddenException;
import com.foodbook.foodbook.common.NotFoundException;
import com.foodbook.foodbook.media.MediaStorage;
import com.foodbook.foodbook.place.Place;
import com.foodbook.foodbook.place.PlaceRepository;
import com.foodbook.foodbook.review.ReviewDtos.*;
import com.foodbook.foodbook.security.CurrentUserService;
import com.foodbook.foodbook.user.User;
import com.foodbook.foodbook.user.UserDtos.UserSummary;
import com.foodbook.foodbook.user.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.time.Instant;
import java.util.*;

@Service
@RequiredArgsConstructor
public class ReviewService {

	public static final int MAX_PHOTOS = 5;

	private final ReviewRepository reviews;
	private final ReviewHelpfulRepository helpful;
	private final PlaceRepository places;
	private final UserRepository users;
	private final CurrentUserService currentUser;
	private final MediaStorage media;

	@Transactional(readOnly = true)
	public ReviewPage forPlace(Long placeId, String sort, int page, int size) {
		if (!places.existsById(placeId)) {
			throw new NotFoundException("Place not found");
		}
		Page<Review> result = reviews.findByPlaceId(placeId, PageRequest.of(Math.max(0, page),
				Math.clamp(size, 1, 50), sortOf(sort)));
		return toPage(result);
	}

	@Transactional(readOnly = true)
	public ReviewPage byUser(String username, int page, int size) {
		User user = users.findByUsernameIgnoreCase(username).orElseThrow(() -> new NotFoundException("User not found"));
		Page<Review> result = reviews.findByAuthorId(user.getId(), PageRequest.of(Math.max(0, page),
				Math.clamp(size, 1, 50), Sort.by(Sort.Direction.DESC, "createdAt", "id")));
		return toPage(result);
	}

	@Transactional(readOnly = true)
	public ReviewView get(Long id) {
		Review r = find(id);
		return toView(r, votedIds(List.of(r)));
	}

	@Transactional
	public ReviewView create(Long placeId, ReviewRequest req, List<MultipartFile> photos) {
		User me = currentUser.get();
		Place place = places.findById(placeId).orElseThrow(() -> new NotFoundException("Place not found"));
		if (reviews.existsByPlaceIdAndAuthorId(placeId, me.getId())) {
			throw new ConflictException("You already reviewed this place; edit your review instead");
		}
		List<MultipartFile> files = nonEmpty(photos);
		if (files.size() > MAX_PHOTOS) {
			throw new BadRequestException("At most " + MAX_PHOTOS + " photos per review");
		}
		Review r = new Review(place, me, req.rating(), clean(req.text()));
		setDishes(r, req);
		files.forEach(f -> r.getPhotos().add(media.storeImage(f)));
		reviews.save(r);
		places.adjustRating(placeId, req.rating(), 1);
		return toView(r, Set.of());
	}

	@Transactional
	public ReviewView update(Long id, ReviewRequest req, List<MultipartFile> photos) {
		Review r = own(id);
		int oldRating = r.getRating();
		List<String> keep = req.keepPhotos() == null ? r.getPhotos() : r.getPhotos().stream()
				.filter(req.keepPhotos()::contains).toList();
		List<MultipartFile> files = nonEmpty(photos);
		if (keep.size() + files.size() > MAX_PHOTOS) {
			throw new BadRequestException("At most " + MAX_PHOTOS + " photos per review");
		}
		List<String> removed = r.getPhotos().stream().filter(u -> !keep.contains(u)).toList();
		List<String> next = new ArrayList<>(keep);
		files.forEach(f -> next.add(media.storeImage(f)));
		r.getPhotos().clear();
		r.getPhotos().addAll(next);
		removed.forEach(media::delete);
		r.setRating(req.rating());
		r.setText(clean(req.text()));
		setDishes(r, req);
		r.setUpdatedAt(Instant.now());
		reviews.flush();
		if (oldRating != req.rating()) {
			places.adjustRating(r.getPlace().getId(), req.rating() - oldRating, 0);
		}
		Review fresh = find(id);
		return toView(fresh, votedIds(List.of(fresh)));
	}

	@Transactional
	public void delete(Long id) {
		Review r = own(id);
		Long placeId = r.getPlace().getId();
		int rating = r.getRating();
		List<String> photos = List.copyOf(r.getPhotos());
		reviews.delete(r);
		reviews.flush();
		places.adjustRating(placeId, -rating, -1);
		photos.forEach(media::delete);
	}

	@Transactional
	public long setHelpful(Long id, boolean vote) {
		User me = currentUser.get();
		Review r = find(id);
		if (r.getAuthor().getId().equals(me.getId())) {
			throw new BadRequestException("You cannot vote for your own review");
		}
		ReviewHelpful.Key key = new ReviewHelpful.Key(me.getId(), id);
		boolean exists = helpful.existsById(key);
		if (vote && !exists) {
			helpful.save(new ReviewHelpful(me.getId(), id));
			reviews.adjustHelpful(id, 1);
		} else if (!vote && exists) {
			helpful.deleteById(key);
			reviews.adjustHelpful(id, -1);
		}
		return find(id).getHelpfulCount();
	}

	// ---------------------------------------------------------------- helpers

	private Review find(Long id) {
		return reviews.findById(id).orElseThrow(() -> new NotFoundException("Review not found"));
	}

	private Review own(Long id) {
		User me = currentUser.get();
		Review r = find(id);
		if (!r.getAuthor().getId().equals(me.getId())) {
			throw new ForbiddenException("This is not your review");
		}
		return r;
	}

	private static Sort sortOf(String sort) {
		return switch (sort == null ? "recent" : sort) {
			case "recent" -> Sort.by(Sort.Direction.DESC, "createdAt", "id");
			case "helpful" -> Sort.by(Sort.Direction.DESC, "helpfulCount", "createdAt", "id");
			case "rating_high" -> Sort.by(Sort.Direction.DESC, "rating", "createdAt", "id");
			case "rating_low" -> Sort.by(Sort.Order.asc("rating"), Sort.Order.desc("createdAt"), Sort.Order.desc("id"));
			default -> throw new BadRequestException("sort must be recent, helpful, rating_high or rating_low");
		};
	}

	private static void setDishes(Review r, ReviewRequest req) {
		r.getDishes().clear();
		if (req.dishes() != null) {
			req.dishes().forEach(d -> r.getDishes().add(new DishRating(d.name().trim(), d.rating())));
		}
	}

	private static List<MultipartFile> nonEmpty(List<MultipartFile> files) {
		return files == null ? List.of() : files.stream().filter(f -> f != null && !f.isEmpty()).toList();
	}

	private static String clean(String text) {
		return text == null || text.isBlank() ? null : text.trim();
	}

	private ReviewPage toPage(Page<Review> result) {
		Set<Long> voted = votedIds(result.getContent());
		return new ReviewPage(result.getContent().stream().map(r -> toView(r, voted)).toList(),
				result.getTotalElements(), result.getNumber(), result.getSize());
	}

	private Set<Long> votedIds(List<Review> list) {
		if (list.isEmpty()) {
			return Set.of();
		}
		return currentUser.currentUserId()
				.map(uid -> helpful.findVotedIds(uid, list.stream().map(Review::getId).toList()))
				.orElse(Set.of());
	}

	private ReviewView toView(Review r, Set<Long> voted) {
		Optional<Long> me = currentUser.currentUserId();
		return new ReviewView(r.getId(), new PlaceRef(r.getPlace().getId(), r.getPlace().getName()),
				UserSummary.of(r.getAuthor()), r.getRating(), r.getText(), List.copyOf(r.getPhotos()),
				r.getDishes().stream().map(d -> new DishRatingInput(d.getName(), d.getRating())).toList(),
				r.getHelpfulCount(), voted.contains(r.getId()),
				me.isPresent() && me.get().equals(r.getAuthor().getId()), r.getCreatedAt(), r.getUpdatedAt());
	}
}
