package com.foodbook.foodbook.review;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.Instant;

/** A "this review was helpful" vote. */
@Entity
@Table(name = "review_helpful")
@Getter
@NoArgsConstructor
public class ReviewHelpful {

	@EmbeddedId
	private Key id;

	@Column(name = "created_at", nullable = false)
	private Instant createdAt;

	public ReviewHelpful(Long userId, Long reviewId) {
		this.id = new Key(userId, reviewId);
		this.createdAt = Instant.now();
	}

	@Embeddable
	public record Key(@Column(name = "user_id") Long userId,
					  @Column(name = "review_id") Long reviewId) implements Serializable {
	}
}
