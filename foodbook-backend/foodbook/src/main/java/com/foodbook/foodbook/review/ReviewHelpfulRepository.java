package com.foodbook.foodbook.review;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.Set;

public interface ReviewHelpfulRepository extends JpaRepository<ReviewHelpful, ReviewHelpful.Key> {

	@Query("select h.id.reviewId from ReviewHelpful h where h.id.userId = :userId and h.id.reviewId in :reviewIds")
	Set<Long> findVotedIds(@Param("userId") Long userId, @Param("reviewIds") Collection<Long> reviewIds);
}
