package com.foodbook.foodbook.community;

import com.foodbook.foodbook.community.CommunityDtos.*;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/questions")
@RequiredArgsConstructor
public class CommunityController {

	private final CommunityService service;

	/** Questions near a point (default 10 km), or the latest everywhere without lat/lng. */
	@GetMapping
	public List<QuestionView> list(@RequestParam(required = false) Double lat,
								   @RequestParam(required = false) Double lng,
								   @RequestParam(required = false) Double radiusKm,
								   @RequestParam(defaultValue = "true") boolean includeResolved,
								   @RequestParam(defaultValue = "30") int limit) {
		return service.list(lat, lng, radiusKm, includeResolved, limit);
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	public QuestionView ask(@Valid @RequestBody QuestionRequest req) {
		return service.ask(req);
	}

	@GetMapping("/{id}")
	public QuestionView get(@PathVariable Long id) {
		return service.get(id);
	}

	@PutMapping("/{id}/resolved")
	public QuestionView resolve(@PathVariable Long id, @RequestBody ResolveRequest req) {
		return service.setResolved(id, req.resolved());
	}

	@DeleteMapping("/{id}")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	public void delete(@PathVariable Long id) {
		service.delete(id);
	}

	/** Chat history: the latest {@code limit} messages (or those before {@code before}, or after {@code after}). */
	@GetMapping("/{id}/messages")
	public List<MessageView> messages(@PathVariable Long id,
									  @RequestParam(required = false) Long before,
									  @RequestParam(required = false) Long after,
									  @RequestParam(defaultValue = "50") int limit) {
		return service.messages(id, before, after, limit);
	}

	@PostMapping("/{id}/messages")
	@ResponseStatus(HttpStatus.CREATED)
	public MessageView post(@PathVariable Long id, @Valid @RequestBody MessageRequest req) {
		return service.post(id, req);
	}
}
