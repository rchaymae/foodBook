package com.foodbook.foodbook.review;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** "The tagine was 5/5": a rating for one dish inside a review. */
@Embeddable
@Getter
@NoArgsConstructor
@AllArgsConstructor
public class DishRating {

	@Column(nullable = false, length = 100)
	private String name;

	@Column(nullable = false)
	private int rating;
}
