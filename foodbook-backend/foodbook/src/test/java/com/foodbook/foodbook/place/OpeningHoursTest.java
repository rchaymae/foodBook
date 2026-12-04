package com.foodbook.foodbook.place;

import org.junit.jupiter.api.Test;

import java.time.DayOfWeek;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

class OpeningHoursTest {

	// 2026-11-30 is a Monday
	private static LocalDateTime at(int day, String time) {
		return LocalDateTime.parse("2026-11-29T" + time).plusDays(day);
	}

	@Test
	void daytimeSlot() {
		OpeningHours h = OpeningHours.of(DayOfWeek.MONDAY, "12:00", "15:00");
		assertThat(h.covers(at(1, "12:00"))).isTrue();
		assertThat(h.covers(at(1, "14:59"))).isTrue();
		assertThat(h.covers(at(1, "15:00"))).isFalse();
		assertThat(h.covers(at(2, "13:00"))).isFalse();
	}

	@Test
	void slotPastMidnightCountsForTheNextMorning() {
		OpeningHours h = OpeningHours.of(DayOfWeek.MONDAY, "19:00", "02:00");
		assertThat(h.covers(at(1, "23:30"))).isTrue();
		assertThat(h.covers(at(2, "01:30"))).isTrue();
		assertThat(h.covers(at(2, "02:00"))).isFalse();
		assertThat(h.covers(at(1, "01:00"))).isFalse();
		// Sunday night into Monday morning wraps around the week
		OpeningHours sunday = OpeningHours.of(DayOfWeek.SUNDAY, "20:00", "03:00");
		assertThat(sunday.covers(at(1, "02:00"))).isTrue();
	}

	@Test
	void distances() {
		// Casablanca Habous to Ain Diab is about 7 km
		assertThat(Geo.distanceKm(33.5776, -7.6012, 33.5952, -7.6712)).isBetween(6.5, 7.0);
		Geo.Box box = Geo.boxAround(33.58, -7.63, 1);
		assertThat(Geo.distanceKm(33.58, -7.63, box.north(), -7.63)).isBetween(0.99, 1.01);
		assertThat(Geo.distanceKm(33.58, -7.63, 33.58, box.east())).isBetween(0.99, 1.01);
	}
}
