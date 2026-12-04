package com.foodbook.foodbook.user;

import com.foodbook.foodbook.user.UserDtos.Profile;
import com.foodbook.foodbook.user.UserDtos.UpdateProfileRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class UserController {

	private final UserService service;

	@GetMapping("/users/{username}")
	public Profile profile(@PathVariable String username) {
		return service.profile(username);
	}

	@GetMapping("/me")
	public Profile me() {
		return service.me();
	}

	@PutMapping("/me")
	public Profile update(@Valid @RequestBody UpdateProfileRequest req) {
		return service.update(req);
	}

	@PostMapping(value = "/me/avatar", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
	public Profile avatar(@RequestPart("file") MultipartFile file) {
		return service.avatar(file);
	}
}
