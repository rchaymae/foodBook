package com.foodbook.foodbook.user;

import com.foodbook.foodbook.common.NotFoundException;
import com.foodbook.foodbook.community.QuestionRepository;
import com.foodbook.foodbook.media.MediaStorage;
import com.foodbook.foodbook.review.ReviewRepository;
import com.foodbook.foodbook.security.CurrentUserService;
import com.foodbook.foodbook.user.UserDtos.Profile;
import com.foodbook.foodbook.user.UserDtos.UpdateProfileRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

@Service
@RequiredArgsConstructor
public class UserService {

	private final UserRepository users;
	private final ReviewRepository reviews;
	private final QuestionRepository questions;
	private final CurrentUserService currentUser;
	private final MediaStorage media;

	@Transactional(readOnly = true)
	public Profile profile(String username) {
		User u = users.findByUsernameIgnoreCase(username).orElseThrow(() -> new NotFoundException("User not found"));
		return profile(u);
	}

	@Transactional(readOnly = true)
	public Profile me() {
		return profile(currentUser.get());
	}

	@Transactional
	public Profile update(UpdateProfileRequest req) {
		User me = currentUser.get();
		me.setDisplayName(req.displayName().trim());
		me.setBio(req.bio() == null || req.bio().isBlank() ? null : req.bio().trim());
		me.setCity(req.city() == null || req.city().isBlank() ? null : req.city().trim());
		return profile(me);
	}

	@Transactional
	public Profile avatar(MultipartFile file) {
		User me = currentUser.get();
		String old = me.getAvatarUrl();
		me.setAvatarUrl(media.storeImage(file));
		media.delete(old);
		return profile(me);
	}

	private Profile profile(User u) {
		boolean isMe = currentUser.currentUserId().map(u.getId()::equals).orElse(false);
		return new Profile(u.getId(), u.getUsername(), u.getDisplayName(), u.getBio(), u.getCity(), u.getAvatarUrl(),
				reviews.countByAuthorId(u.getId()), questions.countByAuthorId(u.getId()),
				reviews.sumHelpfulByAuthor(u.getId()), isMe);
	}
}
