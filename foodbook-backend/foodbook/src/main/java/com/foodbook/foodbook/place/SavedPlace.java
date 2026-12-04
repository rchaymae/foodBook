package com.foodbook.foodbook.place;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.Instant;

/** A place a user bookmarked ("Saved" list). */
@Entity
@Table(name = "saved_places")
@Getter
@NoArgsConstructor
public class SavedPlace {

	@EmbeddedId
	private Key id;

	@Column(name = "created_at", nullable = false)
	private Instant createdAt;

	public SavedPlace(Long userId, Long placeId) {
		this.id = new Key(userId, placeId);
		this.createdAt = Instant.now();
	}

	@Embeddable
	public record Key(@Column(name = "user_id") Long userId,
					  @Column(name = "place_id") Long placeId) implements Serializable {
	}
}
