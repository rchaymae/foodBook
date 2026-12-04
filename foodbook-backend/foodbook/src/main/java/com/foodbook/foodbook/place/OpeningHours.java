package com.foodbook.foodbook.place;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.DayOfWeek;
import java.time.LocalDateTime;
import java.time.LocalTime;

/**
 * One opening slot on one day (1 = Monday ... 7 = Sunday). When {@code closes} is not after
 * {@code opens} the slot runs past midnight into the next day (e.g. 19:00 to 02:00).
 */
@Embeddable
@Getter
@NoArgsConstructor
@AllArgsConstructor
public class OpeningHours {

	@Column(name = "day_of_week", nullable = false)
	private int dayOfWeek;

	@Column(nullable = false)
	private LocalTime opens;

	@Column(nullable = false)
	private LocalTime closes;

	public boolean overnight() {
		return !closes.isAfter(opens);
	}

	/** Whether this slot covers the given local date-time. */
	public boolean covers(LocalDateTime t) {
		int today = t.getDayOfWeek().getValue();
		LocalTime time = t.toLocalTime();
		if (!overnight()) {
			return dayOfWeek == today && !time.isBefore(opens) && time.isBefore(closes);
		}
		int yesterday = t.getDayOfWeek().minus(1).getValue();
		return (dayOfWeek == today && !time.isBefore(opens))
				|| (dayOfWeek == yesterday && time.isBefore(closes));
	}

	public static OpeningHours of(DayOfWeek day, String opens, String closes) {
		return new OpeningHours(day.getValue(), LocalTime.parse(opens), LocalTime.parse(closes));
	}
}
