package com.foodbook.foodbook.review;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface ReviewRepository extends JpaRepository<Review, Long> {

	@EntityGraph(attributePaths = "author")
	Page<Review> findByPlaceId(Long placeId, Pageable pageable);

	@EntityGraph(attributePaths = "place")
	Page<Review> findByAuthorId(Long authorId, Pageable pageable);

	Optional<Review> findByPlaceIdAndAuthorId(Long placeId, Long authorId);

	boolean existsByPlaceIdAndAuthorId(Long placeId, Long authorId);

	long countByAuthorId(Long authorId);

	@Query("select coalesce(sum(r.helpfulCount), 0) from Review r where r.author.id = :authorId")
	long sumHelpfulByAuthor(@Param("authorId") Long authorId);

	/** [rating, count] rows for the rating bars on the place page. */
	@Query("select r.rating, count(r) from Review r where r.place.id = :placeId group by r.rating")
	List<Object[]> ratingDistribution(@Param("placeId") Long placeId);

	/** [dish name, average rating, mentions]: what reviewers recommend at a place. */
	@Query("""
			select lower(d.name), avg(d.rating), count(d) as mentions
			from Review r join r.dishes d
			where r.place.id = :placeId
			group by lower(d.name)
			order by mentions desc, avg(d.rating) desc""")
	List<Object[]> popularDishes(@Param("placeId") Long placeId, Pageable pageable);

	@Modifying(clearAutomatically = true, flushAutomatically = true)
	@Query("update Review r set r.helpfulCount = r.helpfulCount + :delta where r.id = :id")
	void adjustHelpful(@Param("id") Long id, @Param("delta") long delta);
}
