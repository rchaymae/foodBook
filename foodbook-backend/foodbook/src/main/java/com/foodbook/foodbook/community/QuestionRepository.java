package com.foodbook.foodbook.community;

import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface QuestionRepository extends JpaRepository<Question, Long> {

	@EntityGraph(attributePaths = "author")
	@Query("""
			select q from Question q
			where q.latitude between :south and :north and q.longitude between :west and :east
			  and (:includeResolved = true or q.resolved = false)
			order by q.lastMessageAt desc, q.id desc""")
	List<Question> findInBox(@Param("south") double south, @Param("north") double north,
							 @Param("west") double west, @Param("east") double east,
							 @Param("includeResolved") boolean includeResolved, Pageable pageable);

	@EntityGraph(attributePaths = "author")
	@Query("""
			select q from Question q
			where (:includeResolved = true or q.resolved = false)
			order by q.lastMessageAt desc, q.id desc""")
	List<Question> findLatest(@Param("includeResolved") boolean includeResolved, Pageable pageable);

	long countByAuthorId(Long authorId);
}
