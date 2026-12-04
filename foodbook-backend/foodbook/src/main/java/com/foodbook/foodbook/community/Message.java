package com.foodbook.foodbook.community;

import com.foodbook.foodbook.place.Place;
import com.foodbook.foodbook.user.User;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;

/** A chat message in a question thread, optionally pointing at a place on the map. */
@Entity
@Table(name = "messages")
@Getter
@NoArgsConstructor
public class Message {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	private Long id;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "question_id")
	private Question question;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "author_id")
	private User author;

	@Column(nullable = false, length = 1000)
	private String text;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "place_id")
	private Place place;

	@Setter
	@Column(name = "created_at", nullable = false)
	private Instant createdAt;

	public Message(Question question, User author, String text, Place place) {
		this.question = question;
		this.author = author;
		this.text = text;
		this.place = place;
		this.createdAt = Instant.now();
	}
}
