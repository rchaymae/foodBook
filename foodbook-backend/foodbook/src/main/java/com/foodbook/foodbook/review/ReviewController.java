package com.foodbook.foodbook.review;

import com.foodbook.foodbook.review.ReviewDtos.ReviewPage;
import com.foodbook.foodbook.review.ReviewDtos.ReviewRequest;
import com.foodbook.foodbook.review.ReviewDtos.ReviewView;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class ReviewController {

	private final ReviewService service;

	@GetMapping("/places/{placeId}/reviews")
	public ReviewPage forPlace(@PathVariable Long placeId,
							   @RequestParam(defaultValue = "recent") String sort,
							   @RequestParam(defaultValue = "0") int page,
							   @RequestParam(defaultValue = "10") int size) {
		return service.forPlace(placeId, sort, page, size);
	}

	@GetMapping("/users/{username}/reviews")
	public ReviewPage byUser(@PathVariable String username,
							 @RequestParam(defaultValue = "0") int page,
							 @RequestParam(defaultValue = "10") int size) {
		return service.byUser(username, page, size);
	}

	@GetMapping("/reviews/{id}")
	public ReviewView get(@PathVariable Long id) {
		return service.get(id);
	}

	@PostMapping(value = "/places/{placeId}/reviews", consumes = MediaType.APPLICATION_JSON_VALUE)
	@ResponseStatus(HttpStatus.CREATED)
	public ReviewView create(@PathVariable Long placeId, @Valid @RequestBody ReviewRequest req) {
		return service.create(placeId, req, List.of());
	}

	/** Review with photos: a "review" JSON part and up to 5 "photos" parts. */
	@PostMapping(value = "/places/{placeId}/reviews", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
	@ResponseStatus(HttpStatus.CREATED)
	public ReviewView createWithPhotos(@PathVariable Long placeId,
									   @Valid @RequestPart("review") ReviewRequest req,
									   @RequestPart(value = "photos", required = false) List<MultipartFile> photos) {
		return service.create(placeId, req, photos);
	}

	@PutMapping(value = "/reviews/{id}", consumes = MediaType.APPLICATION_JSON_VALUE)
	public ReviewView update(@PathVariable Long id, @Valid @RequestBody ReviewRequest req) {
		return service.update(id, req, List.of());
	}

	@PutMapping(value = "/reviews/{id}", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
	public ReviewView updateWithPhotos(@PathVariable Long id,
									   @Valid @RequestPart("review") ReviewRequest req,
									   @RequestPart(value = "photos", required = false) List<MultipartFile> photos) {
		return service.update(id, req, photos);
	}

	@DeleteMapping("/reviews/{id}")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	public void delete(@PathVariable Long id) {
		service.delete(id);
	}

	@PutMapping("/reviews/{id}/helpful")
	public Map<String, Long> helpful(@PathVariable Long id) {
		return Map.of("helpfulCount", service.setHelpful(id, true));
	}

	@DeleteMapping("/reviews/{id}/helpful")
	public Map<String, Long> unhelpful(@PathVariable Long id) {
		return Map.of("helpfulCount", service.setHelpful(id, false));
	}
}
