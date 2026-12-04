package com.foodbook.foodbook.review;

import com.foodbook.foodbook.place.Place;
import com.foodbook.foodbook.user.User;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

/** One review per user per place. */
@Entity
@Table(name = "reviews")
@Getter
@Setter
@NoArgsConstructor
public class Review {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	private Long id;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "place_id")
	private Place place;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "author_id")
	private User author;

	@Column(nullable = false)
	private int rating;

	@Column(length = 2000)
	private String text;

	@Column(name = "helpful_count", nullable = false)
	private long helpfulCount;

	@Column(name = "created_at", nullable = false)
	private Instant createdAt;

	@Column(name = "updated_at", nullable = false)
	private Instant updatedAt;

	@ElementCollection
	@CollectionTable(name = "review_photos", joinColumns = @JoinColumn(name = "review_id"))
	@OrderColumn(name = "position")
	@Column(name = "url", nullable = false)
	private List<String> photos = new ArrayList<>();

	@ElementCollection
	@CollectionTable(name = "review_dishes", joinColumns = @JoinColumn(name = "review_id"))
	@OrderColumn(name = "position")
	private List<DishRating> dishes = new ArrayList<>();

	public Review(Place place, User author, int rating, String text) {
		this.place = place;
		this.author = author;
		this.rating = rating;
		this.text = text;
		this.createdAt = Instant.now();
		this.updatedAt = this.createdAt;
	}
}
