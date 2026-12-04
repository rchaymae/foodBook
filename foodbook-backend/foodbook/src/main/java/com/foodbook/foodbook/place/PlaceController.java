package com.foodbook.foodbook.place;

import com.foodbook.foodbook.place.PlaceDtos.*;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class PlaceController {

	private final PlaceService service;

	/**
	 * Map search. Examples:
	 * {@code /api/places/search?q=tagine&lat=33.58&lng=-7.63&radiusKm=3&openNow=true}
	 * {@code /api/places/search?north=33.6&south=33.55&east=-7.6&west=-7.66&category=CAFE}
	 */
	@GetMapping("/places/search")
	public SearchResult search(@RequestParam(required = false) String q,
							   @RequestParam(required = false) Double lat,
							   @RequestParam(required = false) Double lng,
							   @RequestParam(required = false) Double radiusKm,
							   @RequestParam(required = false) Double north,
							   @RequestParam(required = false) Double south,
							   @RequestParam(required = false) Double east,
							   @RequestParam(required = false) Double west,
							   @RequestParam(required = false) Category category,
							   @RequestParam(required = false) String cuisine,
							   @RequestParam(required = false) Double minRating,
							   @RequestParam(required = false) Integer maxPrice,
							   @RequestParam(required = false) Boolean openNow,
							   @RequestParam(required = false) String sort,
							   @RequestParam(required = false) Integer page,
							   @RequestParam(required = false) Integer size) {
		return service.search(new SearchQuery(q, lat, lng, radiusKm, north, south, east, west,
				category, cuisine, minRating, maxPrice, openNow, sort, page, size));
	}

	@GetMapping("/places/{id}")
	public PlaceDetail detail(@PathVariable Long id) {
		return service.detail(id);
	}

	@GetMapping("/cuisines")
	public List<CuisineCount> cuisines() {
		return service.cuisines();
	}

	@GetMapping("/categories")
	public Category[] categories() {
		return Category.values();
	}

	/** Suggest a place that is missing from the map. It shows as "not verified" until checked. */
	@PostMapping("/places")
	@ResponseStatus(HttpStatus.CREATED)
	public PlaceDetail create(@Valid @RequestBody PlaceRequest req) {
		return service.create(req);
	}

	@PutMapping("/places/{id}")
	public PlaceDetail update(@PathVariable Long id, @Valid @RequestBody PlaceRequest req) {
		return service.update(id, req);
	}

	@PostMapping(value = "/places/{id}/photo", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
	public PlaceDetail photo(@PathVariable Long id, @RequestPart("file") MultipartFile file) {
		return service.uploadPhoto(id, file);
	}

	@PutMapping("/places/{id}/save")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	public void save(@PathVariable Long id) {
		service.setSaved(id, true);
	}

	@DeleteMapping("/places/{id}/save")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	public void unsave(@PathVariable Long id) {
		service.setSaved(id, false);
	}

	@GetMapping("/me/saved")
	public List<PlaceSummary> saved() {
		return service.saved();
	}
}
