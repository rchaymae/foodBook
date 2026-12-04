package com.foodbook.foodbook.place;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** A dish on the menu, with its price in Moroccan dirhams. */
@Embeddable
@Getter
@NoArgsConstructor
@AllArgsConstructor
public class Dish {

	@Column(nullable = false, length = 100)
	private String name;

	@Column(name = "price_mad")
	private Double priceMad;
}
