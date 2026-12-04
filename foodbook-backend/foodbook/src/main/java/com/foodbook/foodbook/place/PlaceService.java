package com.foodbook.foodbook.place;

import com.foodbook.foodbook.common.BadRequestException;
import com.foodbook.foodbook.common.ForbiddenException;
import com.foodbook.foodbook.common.NotFoundException;
import com.foodbook.foodbook.media.MediaStorage;
import com.foodbook.foodbook.place.PlaceDtos.*;
import com.foodbook.foodbook.review.ReviewRepository;
import com.foodbook.foodbook.security.CurrentUserService;
import com.foodbook.foodbook.user.User;
import com.foodbook.foodbook.user.UserDtos.UserSummary;
import jakarta.persistence.criteria.*;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.*;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class PlaceService {

	/** Never load more than this many candidates for one search. */
	private static final int MAX_CANDIDATES = 2000;
	private static final double DEFAULT_RADIUS_KM = 5;
	private static final double MAX_RADIUS_KM = 50;

	private final PlaceRepository places;
	private final SavedPlaceRepository saves;
	private final ReviewRepository reviews;
	private final CurrentUserService currentUser;
	private final MediaStorage media;

	@Value("${app.timezone}")
	private String timezone;

	LocalDateTime localNow() {
		return LocalDateTime.now(ZoneId.of(timezone));
	}

	// ---------------------------------------------------------------- search

	@Transactional(readOnly = true)
	public SearchResult search(SearchQuery query) {
		int page = Math.max(0, query.page() == null ? 0 : query.page());
		int size = Math.clamp(query.size() == null ? 50 : query.size(), 1, 200);
		boolean hasPoint = Geo.validLatLng(query.lat(), query.lng());
		boolean hasBounds = query.north() != null && query.south() != null && query.east() != null && query.west() != null;
		Double radius = null;
		Geo.Box box = null;
		if (hasBounds) {
			if (query.north() < query.south()) {
				throw new BadRequestException("north must be above south");
			}
			box = new Geo.Box(query.south(), query.west(), query.north(), query.east());
		} else if (hasPoint && query.radiusKm() != null) {
			radius = Math.clamp(query.radiusKm(), 0.1, MAX_RADIUS_KM);
			box = Geo.boxAround(query.lat(), query.lng(), radius);
		}
		if (query.minRating() != null && (query.minRating() < 0 || query.minRating() > 5)) {
			throw new BadRequestException("minRating must be between 0 and 5");
		}

		List<Place> candidates = places.findAll(specification(query, box),
				PageRequest.of(0, MAX_CANDIDATES)).getContent();

		LocalDateTime now = localNow();
		record Hit(Place place, Double distance, Boolean open) {
		}
		List<Hit> hits = new ArrayList<>();
		for (Place p : candidates) {
			Double distance = hasPoint ? Geo.distanceKm(query.lat(), query.lng(), p.getLatitude(), p.getLongitude()) : null;
			if (radius != null && distance > radius) {
				continue;
			}
			Boolean open = p.openAt(now);
			if (Boolean.TRUE.equals(query.openNow()) && !Boolean.TRUE.equals(open)) {
				continue;
			}
			hits.add(new Hit(p, distance, open));
		}

		String sort = query.sort() == null || query.sort().isBlank()
				? (hasPoint ? "distance" : "rating") : query.sort();
		String q = normalize(query.q());
		Comparator<Hit> byRating = Comparator.comparingDouble((Hit h) -> bayesian(h.place())).reversed();
		Comparator<Hit> comparator = switch (sort) {
			case "distance" -> hasPoint ? Comparator.comparingDouble(Hit::distance) : byRating;
			case "rating" -> byRating;
			case "reviews" -> Comparator.comparingLong((Hit h) -> h.place().getReviewCount()).reversed();
			case "relevance" -> Comparator.comparingInt((Hit h) -> relevance(h.place(), q)).reversed()
					.thenComparing(hasPoint ? Comparator.comparingDouble(Hit::distance) : byRating);
			default -> throw new BadRequestException("sort must be relevance, distance, rating or reviews");
		};
		hits.sort(comparator.thenComparing(h -> h.place().getId()));

		List<Hit> pageHits = hits.stream().skip((long) page * size).limit(size).toList();
		Set<Long> saved = savedIds(pageHits.stream().map(h -> h.place().getId()).toList());
		List<PlaceSummary> items = pageHits.stream()
				.map(h -> summary(h.place(), h.distance(), h.open(), saved.contains(h.place().getId())))
				.toList();
		return new SearchResult(items, hits.size(), page, size);
	}

	private Specification<Place> specification(SearchQuery query, Geo.Box box) {
		return (root, cq, cb) -> {
			List<Predicate> where = new ArrayList<>();
			if (box != null) {
				where.add(cb.between(root.get("latitude"), box.south(), box.north()));
				if (box.west() <= box.east()) {
					where.add(cb.between(root.get("longitude"), box.west(), box.east()));
				} else { // the box crosses the 180th meridian
					where.add(cb.or(cb.ge(root.get("longitude"), box.west()), cb.le(root.get("longitude"), box.east())));
				}
			}
			if (query.category() != null) {
				where.add(cb.equal(root.get("category"), query.category()));
			}
			if (query.cuisine() != null && !query.cuisine().isBlank()) {
				where.add(cb.isMember(query.cuisine().trim().toLowerCase(Locale.ROOT), root.<Collection<String>>get("cuisines")));
			}
			if (query.maxPrice() != null) {
				where.add(cb.or(cb.isNull(root.get("priceLevel")), cb.le(root.get("priceLevel"), query.maxPrice())));
			}
			if (query.minRating() != null && query.minRating() > 0) {
				// ratingSum / reviewCount >= minRating, without dividing
				where.add(cb.gt(root.get("reviewCount"), 0));
				where.add(cb.ge(root.<Long>get("ratingSum"),
						cb.prod(root.<Long>get("reviewCount"), query.minRating())));
			}
			String q = normalize(query.q());
			if (!q.isEmpty()) {
				List<Predicate> any = new ArrayList<>();
				for (String word : q.split(" ")) {
					String like = "%" + word + "%";
					any.add(cb.or(
							cb.like(cb.lower(root.get("name")), like),
							cb.like(cb.lower(root.get("neighborhood")), like),
							cb.like(cb.lower(root.get("description")), like),
							exists(root, cq, cb, "cuisines", null, like),
							exists(root, cq, cb, "dishes", "name", like)));
				}
				where.add(cb.and(any.toArray(Predicate[]::new)));
			}
			return cb.and(where.toArray(Predicate[]::new));
		};
	}

	/** EXISTS (a cuisine / dish of this place matches), so places are never duplicated by joins. */
	private static Predicate exists(Root<Place> root, CriteriaQuery<?> cq, CriteriaBuilder cb,
									String collection, String attribute, String like) {
		Subquery<Long> sub = cq.subquery(Long.class);
		Root<Place> inner = sub.from(Place.class);
		Join<Place, ?> join = inner.join(collection);
		Expression<String> value = attribute == null ? join.as(String.class) : join.get(attribute);
		sub.select(inner.get("id")).where(cb.equal(inner.get("id"), root.get("id")), cb.like(cb.lower(value), like));
		return cb.exists(sub);
	}

	static String normalize(String q) {
		return q == null ? "" : q.trim().toLowerCase(Locale.ROOT).replaceAll("[%_\\\\]", " ").replaceAll("\\s+", " ").trim();
	}

	/** Name matches beat cuisine matches, which beat dish and description matches. */
	private static int relevance(Place p, String q) {
		if (q.isEmpty()) {
			return 0;
		}
		String name = p.getName().toLowerCase(Locale.ROOT);
		int score = name.equals(q) ? 100 : name.startsWith(q) ? 60 : name.contains(q) ? 40 : 0;
		for (String word : q.split(" ")) {
			if (p.getCuisines().contains(word)) {
				score += 20;
			}
			if (p.getDishes().stream().anyMatch(d -> d.getName().toLowerCase(Locale.ROOT).contains(word))) {
				score += 10;
			}
		}
		return score;
	}

	/** Average pulled toward 3.5 while a place has few reviews, so one 5-star review is not the top. */
	static double bayesian(Place p) {
		return (p.getRatingSum() + 3.5 * 5) / (p.getReviewCount() + 5.0);
	}

	// ---------------------------------------------------------------- read

	@Transactional(readOnly = true)
	public PlaceDetail detail(Long id) {
		Place p = get(id);
		Optional<Long> me = currentUser.currentUserId();
		Map<Integer, Long> distribution = new TreeMap<>();
		for (int i = 1; i <= 5; i++) {
			distribution.put(i, 0L);
		}
		for (Object[] row : reviews.ratingDistribution(id)) {
			distribution.put(((Number) row[0]).intValue(), ((Number) row[1]).longValue());
		}
		List<PopularDish> popular = reviews.popularDishes(id, PageRequest.of(0, 5)).stream()
				.map(r -> new PopularDish(capitalize((String) r[0]),
						Math.round(((Number) r[1]).doubleValue() * 10) / 10.0, ((Number) r[2]).longValue()))
				.toList();
		boolean saved = me.isPresent() && saves.existsById(new SavedPlace.Key(me.get(), id));
		Long myReviewId = me.flatMap(uid -> reviews.findByPlaceIdAndAuthorId(id, uid)).map(r -> r.getId()).orElse(null);
		User creator = p.getCreatedBy();
		List<HoursView> hours = p.getHours().stream()
				.sorted(Comparator.comparingInt(OpeningHours::getDayOfWeek).thenComparing(OpeningHours::getOpens))
				.map(h -> new HoursView(h.getDayOfWeek(), hhmm(h.getOpens()), hhmm(h.getCloses())))
				.toList();
		return new PlaceDetail(p.getId(), p.getName(), p.getDescription(), p.getCategory(), new LinkedHashSet<>(p.getCuisines()),
				p.getAddress(), p.getNeighborhood(), p.getCity(), p.getLatitude(), p.getLongitude(),
				p.getPhone(), p.getWebsite(), p.getPriceLevel(), p.getPhotoUrl(), p.isVerified(),
				p.rating(), p.getReviewCount(), distribution, p.openAt(localNow()), hours,
				p.getDishes().stream().map(d -> new DishView(d.getName(), d.getPriceMad())).toList(),
				popular, creator == null ? null : UserSummary.of(creator), p.getCreatedAt(),
				saved, myReviewId, me.isPresent() && creator != null && creator.getId().equals(me.get()));
	}

	@Transactional(readOnly = true)
	public List<CuisineCount> cuisines() {
		return places.cuisineCounts().stream()
				.map(r -> new CuisineCount((String) r[0], ((Number) r[1]).longValue()))
				.toList();
	}

	@Transactional(readOnly = true)
	public List<PlaceSummary> saved() {
		User me = currentUser.get();
		List<Long> ids = saves.findPlaceIdsByUser(me.getId());
		Map<Long, Place> byId = places.findAllById(ids).stream().collect(Collectors.toMap(Place::getId, p -> p));
		LocalDateTime now = localNow();
		return ids.stream().map(byId::get).filter(Objects::nonNull)
				.map(p -> summary(p, null, p.openAt(now), true))
				.toList();
	}

	// ---------------------------------------------------------------- write

	@Transactional
	public PlaceDetail create(PlaceRequest req) {
		User me = currentUser.get();
		Place p = new Place();
		p.setCreatedBy(me);
		p.setVerified(false);
		apply(p, req);
		places.save(p);
		return detail(p.getId());
	}

	@Transactional
	public PlaceDetail update(Long id, PlaceRequest req) {
		Place p = ownPlace(id);
		apply(p, req);
		return detail(p.getId());
	}

	@Transactional
	public PlaceDetail uploadPhoto(Long id, MultipartFile file) {
		Place p = ownPlace(id);
		String old = p.getPhotoUrl();
		p.setPhotoUrl(media.storeImage(file));
		media.delete(old);
		return detail(p.getId());
	}

	@Transactional
	public void setSaved(Long id, boolean save) {
		User me = currentUser.get();
		get(id);
		SavedPlace.Key key = new SavedPlace.Key(me.getId(), id);
		if (save && !saves.existsById(key)) {
			saves.save(new SavedPlace(me.getId(), id));
		} else if (!save) {
			saves.deleteById(key);
		}
	}

	private Place ownPlace(Long id) {
		User me = currentUser.get();
		Place p = get(id);
		if (p.getCreatedBy() == null || !p.getCreatedBy().getId().equals(me.getId())) {
			throw new ForbiddenException("Only the person who added this place can edit it");
		}
		if (p.isVerified()) {
			throw new ForbiddenException("Verified places can no longer be edited");
		}
		return p;
	}

	private static void apply(Place p, PlaceRequest req) {
		p.setName(req.name().trim());
		p.setDescription(blankToNull(req.description()));
		p.setCategory(req.category());
		p.setAddress(req.address().trim());
		p.setNeighborhood(blankToNull(req.neighborhood()));
		p.setCity(req.city().trim());
		p.setLatitude(req.latitude());
		p.setLongitude(req.longitude());
		p.setPhone(blankToNull(req.phone()));
		String website = blankToNull(req.website());
		if (website != null && !website.matches("^https?://\\S+$")) {
			throw new BadRequestException("The website must start with http:// or https://");
		}
		p.setWebsite(website);
		p.setPriceLevel(req.priceLevel());
		p.getCuisines().clear();
		if (req.cuisines() != null) {
			req.cuisines().stream().map(c -> c.trim().toLowerCase(Locale.ROOT).replace(' ', '_'))
					.forEach(p.getCuisines()::add);
		}
		p.getDishes().clear();
		if (req.dishes() != null) {
			req.dishes().forEach(d -> p.getDishes().add(new Dish(d.name().trim(), d.priceMad())));
		}
		p.getHours().clear();
		if (req.hours() != null) {
			Set<String> seen = new HashSet<>();
			for (HoursInput h : req.hours()) {
				if (!seen.add(h.dayOfWeek() + "@" + h.opens())) {
					throw new BadRequestException("Two opening slots start at the same time on the same day");
				}
				p.getHours().add(new OpeningHours(h.dayOfWeek(), LocalTime.parse(h.opens()), LocalTime.parse(h.closes())));
			}
		}
	}

	// ---------------------------------------------------------------- helpers

	public Place get(Long id) {
		return places.findById(id).orElseThrow(() -> new NotFoundException("Place not found"));
	}

	public PlaceSummary summary(Place p, Double distance, Boolean open, boolean saved) {
		return new PlaceSummary(p.getId(), p.getName(), p.getCategory(), new LinkedHashSet<>(p.getCuisines()), p.getAddress(),
				p.getNeighborhood(), p.getCity(), p.getLatitude(), p.getLongitude(), p.getPriceLevel(),
				p.getPhotoUrl(), p.rating(), p.getReviewCount(), open,
				distance == null ? null : Geo.round(distance), p.isVerified(), saved);
	}

	private Set<Long> savedIds(List<Long> placeIds) {
		if (placeIds.isEmpty()) {
			return Set.of();
		}
		return currentUser.currentUserId().map(uid -> saves.findSavedIds(uid, placeIds)).orElse(Set.of());
	}

	private static String hhmm(LocalTime t) {
		return String.format("%02d:%02d", t.getHour(), t.getMinute());
	}

	private static String capitalize(String s) {
		return s == null || s.isEmpty() ? s : Character.toUpperCase(s.charAt(0)) + s.substring(1);
	}

	static String blankToNull(String s) {
		return s == null || s.isBlank() ? null : s.trim();
	}
}
