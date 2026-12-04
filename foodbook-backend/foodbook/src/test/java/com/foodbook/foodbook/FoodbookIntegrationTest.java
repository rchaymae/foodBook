package com.foodbook.foodbook;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultMatcher;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.ThreadLocalRandom;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class FoodbookIntegrationTest {

	@Autowired
	MockMvc mvc;

	@Autowired
	ObjectMapper json;

	// ---------------------------------------------------------------- helpers

	private String register(String prefix) throws Exception {
		String username = prefix + UUID.randomUUID().toString().substring(0, 8);
		String body = """
				{"username":"%s","email":"%s@test.dev","password":"password123"}""".formatted(username, username);
		return read(mvc.perform(post("/api/auth/register").contentType(MediaType.APPLICATION_JSON).content(body))
				.andExpect(status().isCreated())).get("token").asText();
	}

	private static MockHttpServletRequestBuilder auth(MockHttpServletRequestBuilder req, String token) {
		return req.header("Authorization", "Bearer " + token);
	}

	private JsonNode read(org.springframework.test.web.servlet.ResultActions actions) throws Exception {
		return json.readTree(actions.andReturn().getResponse().getContentAsString());
	}

	private JsonNode send(MockHttpServletRequestBuilder req, String token, Object body, ResultMatcher expected) throws Exception {
		if (token != null) {
			auth(req, token);
		}
		if (body != null) {
			req.contentType(MediaType.APPLICATION_JSON).content(body instanceof String s ? s : json.writeValueAsString(body));
		}
		return read(mvc.perform(req).andExpect(expected));
	}

	/** Each test works in its own empty spot on the globe, so tests never see each other's places. */
	private static double[] freeSpot() {
		ThreadLocalRandom r = ThreadLocalRandom.current();
		return new double[]{r.nextDouble(-60, 60), r.nextDouble(-170, 170)};
	}

	private long createPlace(String token, String name, String category, String cuisines, double lat, double lng,
							 int price, String hours, String dishes) throws Exception {
		String body = """
				{"name":"%s","category":"%s","cuisines":[%s],"address":"1 Test street","city":"Testville",
				 "latitude":%s,"longitude":%s,"priceLevel":%d,"hours":[%s],"dishes":[%s]}"""
				.formatted(name, category, cuisines, lat, lng, price, hours, dishes);
		return send(post("/api/places"), token, body, status().isCreated()).get("id").asLong();
	}

	private static String allWeek(String opens, String closes) {
		List<String> list = new ArrayList<>();
		for (int d = 1; d <= 7; d++) {
			list.add("{\"dayOfWeek\":%d,\"opens\":\"%s\",\"closes\":\"%s\"}".formatted(d, opens, closes));
		}
		return String.join(",", list);
	}

	private static List<String> names(JsonNode result) {
		List<String> names = new ArrayList<>();
		result.get("items").forEach(i -> names.add(i.get("name").asText()));
		return names;
	}

	// ---------------------------------------------------------------- tests

	@Test
	void anonymousVisitorsCanBrowseButNotWrite() throws Exception {
		mvc.perform(get("/api/places/search")).andExpect(status().isOk());
		mvc.perform(get("/api/cuisines")).andExpect(status().isOk());
		mvc.perform(get("/api/questions")).andExpect(status().isOk());
		mvc.perform(get("/api/places/999999")).andExpect(status().isNotFound())
				.andExpect(jsonPath("$.detail").value("Place not found"));
		mvc.perform(post("/api/questions").contentType(MediaType.APPLICATION_JSON).content("{}"))
				.andExpect(status().isUnauthorized());
		mvc.perform(put("/api/places/1/save")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/me/saved")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/places/search").param("sort", "nope")).andExpect(status().isBadRequest());
	}

	@Test
	void registerLoginAndProfile() throws Exception {
		String username = "chef" + UUID.randomUUID().toString().substring(0, 6);
		send(post("/api/auth/register"), null,
				"{\"username\":\"%s\",\"email\":\"%s@x.dev\",\"password\":\"password123\"}".formatted(username, username),
				status().isCreated());
		send(post("/api/auth/register"), null,
				"{\"username\":\"%s\",\"email\":\"other@x.dev\",\"password\":\"password123\"}".formatted(username),
				status().isConflict());
		send(post("/api/auth/login"), null, "{\"login\":\"%s\",\"password\":\"wrong-password\"}".formatted(username),
				status().isUnauthorized());
		String token = send(post("/api/auth/login"), null,
				"{\"login\":\"%s@x.dev\",\"password\":\"password123\"}".formatted(username), status().isOk())
				.get("token").asText();

		JsonNode me = send(put("/api/me"), token, "{\"displayName\":\"Chef Test\",\"bio\":\"Hi\",\"city\":\"Fès\"}", status().isOk());
		assertThat(me.get("displayName").asText()).isEqualTo("Chef Test");
		assertThat(me.get("me").asBoolean()).isTrue();
		JsonNode publicProfile = send(get("/api/users/" + username), null, null, status().isOk());
		assertThat(publicProfile.get("city").asText()).isEqualTo("Fès");
		assertThat(publicProfile.get("me").asBoolean()).isFalse();

		MockMultipartFile avatar = new MockMultipartFile("file", "a.png", "image/png", new byte[]{1, 2, 3});
		JsonNode withAvatar = read(mvc.perform(auth(multipart("/api/me/avatar").file(avatar), token)).andExpect(status().isOk()));
		assertThat(withAvatar.get("avatarUrl").asText()).startsWith("/media/");
		MockMultipartFile text = new MockMultipartFile("file", "a.txt", "text/plain", new byte[]{1});
		mvc.perform(auth(multipart("/api/me/avatar").file(text), token)).andExpect(status().isBadRequest());
	}

	@Test
	void searchFiltersByDistanceTextCategoryPriceAndRating() throws Exception {
		String owner = register("owner");
		double[] c = freeSpot();
		double lat = c[0], lng = c[1];
		// ~0.5 km, ~2 km and ~20 km north of the centre
		long tagine = createPlace(owner, "Tagine House", "RESTAURANT", "\"moroccan\"", lat + 0.0045, lng, 2,
				allWeek("00:00", "23:59"), "{\"name\":\"Tagine kefta\",\"priceMad\":60}");
		long cafe = createPlace(owner, "Morning Cafe", "CAFE", "\"coffee\",\"breakfast\"", lat + 0.018, lng, 1, "", "");
		long far = createPlace(owner, "Far Seafood", "RESTAURANT", "\"seafood\"", lat + 0.18, lng, 4, "", "");

		JsonNode near = send(get("/api/places/search").param("lat", "" + lat).param("lng", "" + lng)
				.param("radiusKm", "5"), null, null, status().isOk());
		assertThat(names(near)).containsExactly("Tagine House", "Morning Cafe");
		assertThat(near.get("items").get(0).get("distanceKm").asDouble()).isBetween(0.4, 0.6);
		assertThat(near.get("items").get(0).get("openNow").asBoolean()).isTrue();
		assertThat(near.get("items").get(1).get("openNow").isNull()).isTrue();

		JsonNode wide = send(get("/api/places/search").param("lat", "" + lat).param("lng", "" + lng)
				.param("radiusKm", "30"), null, null, status().isOk());
		assertThat(names(wide)).containsExactly("Tagine House", "Morning Cafe", "Far Seafood");

		// map bounds
		JsonNode box = send(get("/api/places/search").param("south", "" + (lat + 0.01)).param("north", "" + (lat + 0.02))
				.param("west", "" + (lng - 0.01)).param("east", "" + (lng + 0.01)), null, null, status().isOk());
		assertThat(names(box)).containsExactly("Morning Cafe");

		// a dish name finds the place; so does a cuisine
		String area = "&lat=%s&lng=%s&radiusKm=30".formatted(lat, lng);
		assertThat(names(send(get("/api/places/search?q=KEFTA" + area), null, null, status().isOk())))
				.containsExactly("Tagine House");
		assertThat(names(send(get("/api/places/search?q=breakfast" + area), null, null, status().isOk())))
				.containsExactly("Morning Cafe");
		assertThat(names(send(get("/api/places/search?category=CAFE" + area), null, null, status().isOk())))
				.containsExactly("Morning Cafe");
		assertThat(names(send(get("/api/places/search?cuisine=seafood" + area), null, null, status().isOk())))
				.containsExactly("Far Seafood");
		assertThat(names(send(get("/api/places/search?maxPrice=2" + area), null, null, status().isOk())))
				.containsExactly("Tagine House", "Morning Cafe");
		assertThat(names(send(get("/api/places/search?openNow=true" + area), null, null, status().isOk())))
				.containsExactly("Tagine House");

		// ratings: Far Seafood gets two 5-star reviews, the cafe one 2-star review
		String a = register("rater"), b = register("rater");
		send(post("/api/places/" + far + "/reviews"), a, "{\"rating\":5}", status().isCreated());
		send(post("/api/places/" + far + "/reviews"), b, "{\"rating\":5}", status().isCreated());
		send(post("/api/places/" + cafe + "/reviews"), a, "{\"rating\":2}", status().isCreated());
		assertThat(names(send(get("/api/places/search?minRating=4" + area), null, null, status().isOk())))
				.containsExactly("Far Seafood");
		assertThat(names(send(get("/api/places/search?sort=rating" + area), null, null, status().isOk())))
				.containsExactly("Far Seafood", "Tagine House", "Morning Cafe");
		assertThat(names(send(get("/api/places/search?sort=reviews&size=1" + area), null, null, status().isOk())))
				.containsExactly("Far Seafood");
		assertThat(tagine).isPositive();
	}

	@Test
	void reviewLifecycleKeepsPlaceRatingInSync() throws Exception {
		String owner = register("owner"), alice = register("alice"), bob = register("bob");
		double[] c = freeSpot();
		long place = createPlace(owner, "Pastilla Corner", "RESTAURANT", "\"moroccan\"", c[0], c[1], 2, "",
				"{\"name\":\"Pastilla\",\"priceMad\":90}");

		MockMultipartFile review = new MockMultipartFile("review", "", "application/json",
				"{\"rating\":4,\"text\":\"Great\",\"dishes\":[{\"name\":\"Pastilla\",\"rating\":5}]}".getBytes());
		MockMultipartFile photo = new MockMultipartFile("photos", "p.jpg", "image/jpeg", new byte[]{1, 2, 3});
		JsonNode created = read(mvc.perform(auth(multipart("/api/places/" + place + "/reviews").file(review).file(photo), alice))
				.andExpect(status().isCreated()));
		long reviewId = created.get("id").asLong();
		assertThat(created.get("photos")).hasSize(1);
		assertThat(created.get("mine").asBoolean()).isTrue();
		String photoUrl = created.get("photos").get(0).asText();
		mvc.perform(get(photoUrl)).andExpect(status().isOk());

		// one review per person and place
		send(post("/api/places/" + place + "/reviews"), alice, "{\"rating\":3}", status().isConflict());
		send(post("/api/places/" + place + "/reviews"), bob, "{\"rating\":9}", status().isBadRequest());
		send(post("/api/places/" + place + "/reviews"), bob, "{\"rating\":2}", status().isCreated());

		JsonNode detail = send(get("/api/places/" + place), alice, null, status().isOk());
		assertThat(detail.get("rating").asDouble()).isEqualTo(3.0);
		assertThat(detail.get("reviewCount").asLong()).isEqualTo(2);
		assertThat(detail.get("myReviewId").asLong()).isEqualTo(reviewId);
		assertThat(detail.get("ratingDistribution").get("4").asLong()).isEqualTo(1);
		assertThat(detail.get("popularDishes").get(0).get("name").asText()).isEqualTo("Pastilla");

		// only the author edits; editing the rating moves the average; dropped photos are deleted
		send(put("/api/reviews/" + reviewId), bob, "{\"rating\":1}", status().isForbidden());
		JsonNode edited = send(put("/api/reviews/" + reviewId), alice, "{\"rating\":5,\"text\":\"Even better\",\"keepPhotos\":[]}",
				status().isOk());
		assertThat(edited.get("photos")).isEmpty();
		mvc.perform(get(photoUrl)).andExpect(status().isNotFound());
		assertThat(send(get("/api/places/" + place), null, null, status().isOk()).get("rating").asDouble()).isEqualTo(3.5);

		// helpful votes: not on your own review, idempotent
		send(put("/api/reviews/" + reviewId + "/helpful"), alice, null, status().isBadRequest());
		send(put("/api/reviews/" + reviewId + "/helpful"), bob, null, status().isOk());
		JsonNode votes = send(put("/api/reviews/" + reviewId + "/helpful"), bob, null, status().isOk());
		assertThat(votes.get("helpfulCount").asLong()).isEqualTo(1);
		JsonNode list = send(get("/api/places/" + place + "/reviews?sort=helpful"), bob, null, status().isOk());
		assertThat(list.get("items").get(0).get("id").asLong()).isEqualTo(reviewId);
		assertThat(list.get("items").get(0).get("helpfulByMe").asBoolean()).isTrue();
		send(delete("/api/reviews/" + reviewId + "/helpful"), bob, null, status().isOk());

		// deleting brings the average back to Bob's review only
		send(delete("/api/reviews/" + reviewId), bob, null, status().isForbidden());
		mvc.perform(auth(delete("/api/reviews/" + reviewId), alice)).andExpect(status().isNoContent());
		JsonNode after = send(get("/api/places/" + place), null, null, status().isOk());
		assertThat(after.get("rating").asDouble()).isEqualTo(2.0);
		assertThat(after.get("reviewCount").asLong()).isEqualTo(1);
	}

	@Test
	void suggestedPlacesSavesAndOvernightHours() throws Exception {
		String me = register("me"), other = register("other");
		double[] c = freeSpot();
		JsonNode created = send(post("/api/places"), me, """
				{"name":"Night Snack","category":"STREET_FOOD","cuisines":["Street Food"],"address":"x","city":"Casa",
				 "latitude":%s,"longitude":%s,"website":"https://example.org",
				 "hours":[{"dayOfWeek":1,"opens":"20:00","closes":"02:00"}]}""".formatted(c[0], c[1]), status().isCreated());
		long id = created.get("id").asLong();
		assertThat(created.get("verified").asBoolean()).isFalse();
		assertThat(created.get("mine").asBoolean()).isTrue();
		assertThat(created.get("cuisines").get(0).asText()).isEqualTo("street_food");
		assertThat(created.get("hours").get(0).get("closes").asText()).isEqualTo("02:00");

		send(post("/api/places"), me, "{\"name\":\"\",\"category\":\"CAFE\"}", status().isBadRequest());
		send(post("/api/places"), me, """
				{"name":"Bad","category":"CAFE","address":"x","city":"y","latitude":1,"longitude":1,"website":"javascript:alert(1)"}""",
				status().isBadRequest());
		send(put("/api/places/" + id), other, created.toString(), status().isForbidden());

		mvc.perform(auth(put("/api/places/" + id + "/save"), other)).andExpect(status().isNoContent());
		mvc.perform(auth(put("/api/places/" + id + "/save"), other)).andExpect(status().isNoContent());
		JsonNode saved = send(get("/api/me/saved"), other, null, status().isOk());
		assertThat(saved).hasSize(1);
		assertThat(saved.get(0).get("saved").asBoolean()).isTrue();
		assertThat(send(get("/api/places/" + id), other, null, status().isOk()).get("saved").asBoolean()).isTrue();
		mvc.perform(auth(delete("/api/places/" + id + "/save"), other)).andExpect(status().isNoContent());
		assertThat(send(get("/api/me/saved"), other, null, status().isOk())).isEmpty();
	}

	@Test
	void communityQuestionsAndChat() throws Exception {
		String asker = register("asker"), helper = register("helper");
		double[] c = freeSpot();
		long place = createPlace(helper, "Harira Spot", "STREET_FOOD", "\"soup\"", c[0], c[1], 1, "", "");

		JsonNode q = send(post("/api/questions"), asker, """
				{"text":"Where is the best harira around here?","areaName":"Centre","latitude":%s,"longitude":%s}"""
				.formatted(c[0], c[1]), status().isCreated());
		long qid = q.get("id").asLong();
		send(post("/api/questions"), asker, "{\"text\":\"Hi\",\"latitude\":0,\"longitude\":0}", status().isBadRequest());

		send(post("/api/questions/" + qid + "/messages"), helper, "{\"text\":\"Try this one\",\"placeId\":" + place + "}",
				status().isCreated());
		send(post("/api/questions/" + qid + "/messages"), asker, "{\"text\":\"Thanks!\"}", status().isCreated());
		send(post("/api/questions/" + qid + "/messages"), asker, "{\"text\":\"x\",\"placeId\":99999999}", status().isBadRequest());
		send(post("/api/questions/" + qid + "/messages"), null, "{\"text\":\"anon\"}", status().isUnauthorized());

		JsonNode messages = send(get("/api/questions/" + qid + "/messages"), null, null, status().isOk());
		assertThat(messages).hasSize(2);
		assertThat(messages.get(0).get("place").get("name").asText()).isEqualTo("Harira Spot");
		assertThat(messages.get(1).get("text").asText()).isEqualTo("Thanks!");
		long firstId = messages.get(0).get("id").asLong();
		assertThat(send(get("/api/questions/" + qid + "/messages?after=" + firstId), null, null, status().isOk())).hasSize(1);
		assertThat(send(get("/api/questions/" + qid + "/messages?limit=1"), null, null, status().isOk())
				.get(0).get("text").asText()).isEqualTo("Thanks!");

		JsonNode nearby = send(get("/api/questions").param("lat", "" + c[0]).param("lng", "" + (c[1] + 0.01))
				.param("radiusKm", "5"), null, null, status().isOk());
		assertThat(nearby).hasSize(1);
		assertThat(nearby.get(0).get("messageCount").asLong()).isEqualTo(2);
		assertThat(nearby.get(0).get("distanceKm").asDouble()).isPositive();

		send(put("/api/questions/" + qid + "/resolved"), helper, "{\"resolved\":true}", status().isForbidden());
		assertThat(send(put("/api/questions/" + qid + "/resolved"), asker, "{\"resolved\":true}", status().isOk())
				.get("resolved").asBoolean()).isTrue();
		assertThat(send(get("/api/questions").param("lat", "" + c[0]).param("lng", "" + c[1])
				.param("includeResolved", "false"), null, null, status().isOk())).isEmpty();

		send(delete("/api/questions/" + qid), helper, null, status().isForbidden());
		mvc.perform(auth(delete("/api/questions/" + qid), asker)).andExpect(status().isNoContent());
		mvc.perform(get("/api/questions/" + qid)).andExpect(status().isNotFound());
	}
}
