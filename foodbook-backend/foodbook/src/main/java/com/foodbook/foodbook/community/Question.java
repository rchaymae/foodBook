package com.foodbook.foodbook.community;

import com.foodbook.foodbook.user.User;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;

/** "Where can I find good pastilla near Maarif?" — answered by other people in a live chat thread. */
@Entity
@Table(name = "questions")
@Getter
@Setter
@NoArgsConstructor
public class Question {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	private Long id;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "author_id")
	private User author;

	@Column(nullable = false, length = 500)
	private String text;

	@Column(name = "area_name", length = 120)
	private String areaName;

	@Column(nullable = false)
	private double latitude;

	@Column(nullable = false)
	private double longitude;

	@Column(nullable = false)
	private boolean resolved;

	@Column(name = "message_count", nullable = false)
	private long messageCount;

	@Column(name = "last_message_at", nullable = false)
	private Instant lastMessageAt;

	@Column(name = "created_at", nullable = false)
	private Instant createdAt;

	public Question(User author, String text, String areaName, double latitude, double longitude) {
		this.author = author;
		this.text = text;
		this.areaName = areaName;
		this.latitude = latitude;
		this.longitude = longitude;
		this.createdAt = Instant.now();
		this.lastMessageAt = this.createdAt;
	}
}
