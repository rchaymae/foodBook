package com.foodbook.foodbook.place;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.List;
import java.util.Set;

public interface SavedPlaceRepository extends JpaRepository<SavedPlace, SavedPlace.Key> {

	@Query("select s.id.placeId from SavedPlace s where s.id.userId = :userId and s.id.placeId in :placeIds")
	Set<Long> findSavedIds(@Param("userId") Long userId, @Param("placeIds") Collection<Long> placeIds);

	@Query("select s.id.placeId from SavedPlace s where s.id.userId = :userId order by s.createdAt desc")
	List<Long> findPlaceIdsByUser(@Param("userId") Long userId);
}
