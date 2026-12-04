package com.foodbook.foodbook.place;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface PlaceRepository extends JpaRepository<Place, Long>, JpaSpecificationExecutor<Place> {

	@Modifying(clearAutomatically = true, flushAutomatically = true)
	@Query("update Place p set p.ratingSum = p.ratingSum + :sumDelta, p.reviewCount = p.reviewCount + :countDelta where p.id = :id")
	void adjustRating(@Param("id") Long id, @Param("sumDelta") long sumDelta, @Param("countDelta") long countDelta);

	/** Cuisine keys with the number of places serving them, most common first. */
	@Query("select c, count(p) as n from Place p join p.cuisines c group by c order by n desc, c")
	List<Object[]> cuisineCounts();
}
