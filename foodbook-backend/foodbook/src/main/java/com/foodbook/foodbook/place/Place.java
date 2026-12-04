package com.foodbook.foodbook.place;

import com.foodbook.foodbook.user.User;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

@Entity
@Table(name = "places")
@Getter
@Setter
@NoArgsConstructor
public class Place {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	private Long id;

	@Column(nullable = false, length = 120)
	private String name;

	@Column(length = 1000)
	private String description;

	@Enumerated(EnumType.STRING)
	@Column(nullable = false, length = 20)
	private Category category;

	@Column(nullable = false)
	private String address;

	@Column(length = 80)
	private String neighborhood;

	@Column(nullable = false, length = 80)
	private String city;

	@Column(nullable = false)
	private double latitude;

	@Column(nullable = false)
	private double longitude;

	@Column(length = 40)
	private String phone;

	private String website;

	/** 1 = cheap ... 4 = expensive. */
	@Column(name = "price_level")
	private Integer priceLevel;

	@Column(name = "photo_url")
	private String photoUrl;

	/** Seeded and checked places are verified; places suggested by users are not until reviewed. */
	@Column(nullable = false)
	private boolean verified;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "created_by")
	private User createdBy;

	@Column(name = "rating_sum", nullable = false)
	private long ratingSum;

	@Column(name = "review_count", nullable = false)
	private long reviewCount;

	@Column(name = "created_at", nullable = false)
	private Instant createdAt = Instant.now();

	/** Lower-case cuisine keys such as "moroccan" or "seafood"; clients translate them. */
	@ElementCollection
	@CollectionTable(name = "place_cuisines", joinColumns = @JoinColumn(name = "place_id"))
	@Column(name = "cuisine", nullable = false, length = 40)
	private Set<String> cuisines = new LinkedHashSet<>();

	@ElementCollection
	@CollectionTable(name = "place_dishes", joinColumns = @JoinColumn(name = "place_id"))
	@OrderColumn(name = "position")
	private List<Dish> dishes = new ArrayList<>();

	@ElementCollection
	@CollectionTable(name = "place_hours", joinColumns = @JoinColumn(name = "place_id"))
	private List<OpeningHours> hours = new ArrayList<>();

	public Double rating() {
		return reviewCount == 0 ? null : Math.round(ratingSum * 10.0 / reviewCount) / 10.0;
	}

	/** Open right now; {@code null} when the hours are unknown. */
	public Boolean openAt(LocalDateTime localNow) {
		if (hours.isEmpty()) {
			return null;
		}
		return hours.stream().anyMatch(h -> h.covers(localNow));
	}
}
