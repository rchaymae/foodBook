package com.foodbook.foodbook.community;

import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface MessageRepository extends JpaRepository<Message, Long> {

	/** Newest first; the service reverses the page so the chat reads top to bottom. */
	@EntityGraph(attributePaths = {"author", "place"})
	@Query("select m from Message m where m.question.id = :questionId and (:before is null or m.id < :before) order by m.id desc")
	List<Message> findPage(@Param("questionId") Long questionId, @Param("before") Long before, Pageable pageable);

	/** Messages after the last one a client has, used to catch up after a reconnect. */
	@EntityGraph(attributePaths = {"author", "place"})
	@Query("select m from Message m where m.question.id = :questionId and m.id > :after order by m.id asc")
	List<Message> findAfter(@Param("questionId") Long questionId, @Param("after") Long after, Pageable pageable);
}
