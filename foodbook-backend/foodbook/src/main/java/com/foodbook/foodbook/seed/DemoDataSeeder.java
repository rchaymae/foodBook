package com.foodbook.foodbook.seed;

import com.foodbook.foodbook.community.Message;
import com.foodbook.foodbook.community.MessageRepository;
import com.foodbook.foodbook.community.Question;
import com.foodbook.foodbook.community.QuestionRepository;
import com.foodbook.foodbook.place.*;
import com.foodbook.foodbook.review.DishRating;
import com.foodbook.foodbook.review.Review;
import com.foodbook.foodbook.review.ReviewRepository;
import com.foodbook.foodbook.user.User;
import com.foodbook.foodbook.user.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.Duration;
import java.time.Instant;
import java.util.*;

/**
 * Fills an empty database with a demo map of Casablanca. The places are fictional (invented names
 * in real neighbourhoods) so no real business gets made-up reviews. Demo password: foodbook123.
 */
@Component
@ConditionalOnProperty(name = "app.seed.enabled", havingValue = "true")
@RequiredArgsConstructor
@Slf4j
public class DemoDataSeeder implements ApplicationRunner {

	public static final String DEMO_PASSWORD = "foodbook123";
	private static final String CITY = "Casablanca";

	private final UserRepository users;
	private final PlaceRepository places;
	private final ReviewRepository reviews;
	private final QuestionRepository questions;
	private final MessageRepository messages;
	private final PasswordEncoder passwordEncoder;

	private final Random random = new Random(42);

	@Override
	@Transactional
	public void run(ApplicationArguments args) {
		if (users.count() > 0) {
			return;
		}
		String hash = passwordEncoder.encode(DEMO_PASSWORD);
		List<User> people = List.of(
				user("salma", "Salma B.", "Je teste tous les msemen de Casa. Team amlou.", "Casablanca", hash),
				user("youssef", "Youssef", "Seafood hunter, Corniche regular.", "Casablanca", hash),
				user("nora", "Nora", "Pastry chef on weekends. Les cornes de gazelle, c'est sérieux.", "Rabat", hash),
				user("karim", "Karim El A.", "Street food after midnight.", "Casablanca", hash),
				user("ines", "Inès", "Vegetarian, always looking for good salads and zaalouk.", "Casablanca", hash));
		users.saveAll(people);

		List<Place> all = new ArrayList<>();
		// name, category, cuisines, neighbourhood, address, lat, lng, price, hours, description, dishes
		all.add(place("Dar Zellige Tables", Category.RESTAURANT, "moroccan", "Habous", "Rue des Habous (demo)",
				33.5776, -7.6012, 2, LUNCH_DINNER, "Tagines cooked slowly in clay, under painted cedar ceilings.",
				dish("Tagine poulet citron confit", 85), dish("Couscous sept légumes", 90), dish("Pastilla au poulet", 95)));
		all.add(place("Le Comptoir du Msemen", Category.BAKERY, "moroccan,breakfast", "Derb Sultan", "Bd Mohammed VI (demo)",
				33.5739, -7.6051, 1, EARLY, "Msemen, harcha and baghrir straight from the griddle, with amlou and honey.",
				dish("Msemen amlou", 8), dish("Harcha", 5), dish("Baghrir miel beurre", 10)));
		all.add(place("Sardine & Sel", Category.SEAFOOD_STALL, "seafood,moroccan", "Old Medina", "Near Bab Marrakech (demo)",
				33.6016, -7.6178, 1, LATE_LUNCH, "Charcoal-grilled sardines and fried calamari, eaten at the counter.",
				dish("Sardines grillées", 30), dish("Calamars frits", 45), dish("Salade marocaine", 15)));
		all.add(place("Corniche Oyster Bar", Category.RESTAURANT, "seafood,french", "Ain Diab", "Boulevard de la Corniche (demo)",
				33.5952, -7.6712, 4, LUNCH_DINNER, "Oysters from Dakhla, grilled fish and a terrace facing the Atlantic.",
				dish("Huîtres de Dakhla (x6)", 120), dish("Loup grillé", 220), dish("Paella de la mer", 180)));
		all.add(place("Maarif Burger Lab", Category.FAST_FOOD, "burgers,american", "Maarif", "Rue Abou Bakr Al Kadiri (demo)",
				33.5806, -7.6331, 2, NOON_LATE, "Smash burgers with homemade sauces and harissa mayo.",
				dish("Smash classic", 65), dish("Chicken chermoula burger", 70), dish("Frites maison", 25)));
		all.add(place("Café Bleu Gauthier", Category.CAFE, "coffee,breakfast", "Gauthier", "Rue Ibnou Battouta (demo)",
				33.5918, -7.6287, 2, CAFE, "Specialty coffee, avocado toast and a quiet patio.",
				dish("Flat white", 30), dish("Avocado toast", 55), dish("Granola bowl", 45)));
		all.add(place("La Corne de Gazelle", Category.PASTRY, "moroccan,pastry", "Habous", "Place des Habous (demo)",
				33.5769, -7.6020, 2, BAKERY, "Traditional Moroccan pastries sold by the kilo: cornes de gazelle, ghriba, chebakia.",
				dish("Cornes de gazelle (kg)", 180), dish("Ghriba aux amandes (kg)", 120), dish("Chebakia (kg)", 90)));
		all.add(place("Snack Karim Nuit", Category.STREET_FOOD, "moroccan,sandwiches", "Derb Sultan", "Rue de Strasbourg (demo)",
				33.5762, -7.6075, 1, NIGHT, "Kefta and merguez sandwiches until late at night.",
				dish("Sandwich kefta", 20), dish("Sandwich merguez", 20), dish("Bissara", 10)));
		all.add(place("Bourgogne Sushi House", Category.RESTAURANT, "japanese,sushi", "Bourgogne", "Rue Jean Jaurès (demo)",
				33.5992, -7.6389, 3, LUNCH_DINNER, "Sushi, ramen and a Moroccan-Japanese California roll with ras el hanout.",
				dish("Plateau 18 pièces", 150), dish("Ramen poulet", 95), dish("California roll chermoula", 70)));
		all.add(place("Trattoria Racine", Category.RESTAURANT, "italian,pizza", "Racine", "Boulevard d'Anfa (demo)",
				33.5884, -7.6377, 3, LUNCH_DINNER, "Wood-fired pizza and fresh pasta.",
				dish("Pizza margherita", 75), dish("Pâtes aux fruits de mer", 120), dish("Tiramisu", 45)));
		all.add(place("Harira du Marché", Category.STREET_FOOD, "moroccan,soup", "Marché Central", "Rue Allal Ben Abdellah (demo)",
				33.5968, -7.6148, 1, EVENING, "Harira with dates and chebakia, the way grandmothers make it.",
				dish("Harira + dattes", 12), dish("Chebakia (x3)", 6), dish("Oeuf dur cumin", 3)));
		all.add(place("Green Zaalouk", Category.RESTAURANT, "vegetarian,moroccan,healthy", "Maarif", "Rue Normandie (demo)",
				33.5824, -7.6359, 2, NOON_LATE, "Vegetarian Moroccan plates: zaalouk, taktouka, lentil tagine, salads.",
				dish("Assiette zaalouk & taktouka", 60), dish("Tagine de lentilles", 65), dish("Buddha bowl", 70)));
		all.add(place("Glaces de l'Océan", Category.ICE_CREAM, "ice_cream,dessert", "Ain Diab", "Corniche (demo)",
				33.5938, -7.6668, 2, AFTERNOON_LATE, "Gelato with local flavours: amlou, orange blossom, fig.",
				dish("2 boules", 30), dish("Coupe amlou", 45)));
		all.add(place("Tanjia Chez Mustapha", Category.RESTAURANT, "moroccan", "Old Medina", "Derb (demo)",
				33.6031, -7.6195, 1, LUNCH, "Tanjia slow-cooked overnight in the hammam embers.",
				dish("Tanjia (1/2 kg)", 90), dish("Pain & olives", 5)));
		all.add(place("Anfa Brunch Club", Category.CAFE, "breakfast,coffee,french", "Anfa", "Boulevard d'Anfa (demo)",
				33.5859, -7.6551, 3, CAFE, "Weekend brunch: Moroccan, French and English plates.",
				dish("Brunch beldi", 120), dish("Eggs benedict", 85), dish("Jus d'orange frais", 25)));
		all.add(place("Pizza Oasis 24", Category.FAST_FOOD, "pizza", "Oasis", "Boulevard Al Qods (demo)",
				33.5533, -7.6328, 1, NOON_LATE, "Pizzas by the slice and calzones.",
				dish("Part de pizza", 15), dish("Calzone", 45)));
		all.add(place("Le Rif Grill", Category.RESTAURANT, "moroccan,grill", "Hay Hassani", "Bd Al Massira (demo)",
				33.5624, -7.6723, 2, NOON_LATE, "Mechoui and grilled brochettes by weight.",
				dish("Méchoui (250 g)", 80), dish("Brochettes kefta", 50), dish("Tangia", 85)));
		all.add(place("Boulangerie des Roches", Category.BAKERY, "french,pastry,breakfast", "Bourgogne", "Rue d'Alger (demo)",
				33.6001, -7.6352, 1, BAKERY, "Croissants, baguettes and Moroccan breads from the stone oven.",
				dish("Croissant", 6), dish("Baguette tradition", 4), dish("Khobz", 2)));
		all.add(place("Taco Atlas", Category.FAST_FOOD, "mexican,tacos", "Maarif", "Rue Ibn Tachfine (demo)",
				33.5791, -7.6298, 2, NOON_LATE, "Tacos with a Moroccan twist: kefta, chicken chermoula, cheese sauce.",
				dish("Taco M kefta", 45), dish("Taco L poulet", 55)));
		all.add(place("Riad du Thé", Category.CAFE, "moroccan,tea,dessert", "Habous", "Place Moulay Youssef (demo)",
				33.5781, -7.6003, 1, CAFE, "Mint tea, sellou and slow afternoons.",
				dish("Thé à la menthe", 10), dish("Sellou", 20)));
		all.add(place("Poissonnerie du Port", Category.MARKET, "seafood", "Port", "Port de pêche (demo)",
				33.6062, -7.6123, 2, MORNING_MARKET, "Buy fish at the stall and have it grilled next door.",
				dish("Grillade du jour (kg)", 120)));
		all.add(place("Dragon d'Or Sidi Maarouf", Category.RESTAURANT, "chinese", "Sidi Maarouf", "Casanearshore (demo)",
				33.5338, -7.6402, 2, LUNCH_DINNER, "Dumplings and stir-fried noodles for the office crowd.",
				dish("Raviolis vapeur", 55), dish("Nouilles sautées boeuf", 75)));
		all.add(place("Shawarma Ain Sebaa", Category.STREET_FOOD, "middle_eastern,sandwiches", "Ain Sebaa", "Route de Rabat (demo)",
				33.6043, -7.5372, 1, NOON_LATE, "Chicken shawarma with garlic sauce and pickles.",
				dish("Shawarma poulet", 25), dish("Assiette shawarma", 50)));
		all.add(place("Beldi Bowl", Category.RESTAURANT, "healthy,vegetarian", "Gauthier", "Rue d'Avignon (demo)",
				33.5935, -7.6266, 2, LUNCH, "Bowls of quinoa, couscous and roasted vegetables.",
				dish("Bowl couscous légumes", 65), dish("Bowl poulet chermoula", 75)));
		all.add(place("Crêperie Racine", Category.CAFE, "french,dessert", "Racine", "Rue Ibnou Mounir (demo)",
				33.5871, -7.6405, 2, AFTERNOON_LATE, "Sweet and savoury crepes, and Moroccan rghaif.",
				dish("Crêpe complète", 45), dish("Crêpe nutella banane", 35), dish("Rghaif miel", 15)));

		// one place a user suggested; not verified yet
		Place suggested = place("Stand Bocadillo Karim", Category.STREET_FOOD, "sandwiches,spanish", "Maarif",
				"Corner near the twin center (demo)", 33.5862, -7.6328, 1, NIGHT,
				"Tiny stand with Spanish-style bocadillos. Suggested by a user.",
				dish("Bocadillo tortilla", 25));
		suggested.setVerified(false);
		suggested.setCreatedBy(people.get(3));
		all.add(suggested);
		places.saveAll(all);

		seedReviews(people, all);
		seedCommunity(people, all);
		log.info("Seeded demo data: {} users, {} places in {} (password '{}')", people.size(), all.size(), CITY, DEMO_PASSWORD);
	}

	// ---------------------------------------------------------------- reviews

	private static final String[][] REVIEW_TEXTS = {
			{"Excellent, on reviendra ! Service rapide et portions généreuses.", "5"},
			{"Best I've had in Casa so far. Go early, it fills up fast.", "5"},
			{"Très bon rapport qualité-prix. Un peu bruyant le soir.", "4"},
			{"Good food, friendly staff. The wait was a bit long on Friday.", "4"},
			{"Correct sans plus. Le pain était froid.", "3"},
			{"Decent, but I expected more after all the hype.", "3"},
			{"Déçu cette fois-ci, plat trop salé.", "2"},
			{"Délicieux ! Le chef est passé nous saluer.", "5"},
			{"Perfect spot after the beach. Ask for the daily special.", "4"},
			{"Bon accueil, propre, et les prix sont affichés.", "4"},
	};

	private void seedReviews(List<User> people, List<Place> all) {
		Instant now = Instant.now();
		for (Place place : all) {
			int count = place.isVerified() ? 1 + random.nextInt(people.size()) : 0;
			List<User> shuffled = new ArrayList<>(people);
			Collections.shuffle(shuffled, random);
			for (int i = 0; i < count; i++) {
				String[] text = REVIEW_TEXTS[random.nextInt(REVIEW_TEXTS.length)];
				int rating = Integer.parseInt(text[1]);
				Review r = new Review(place, shuffled.get(i), rating, text[0]);
				Instant at = now.minus(Duration.ofHours(6 + random.nextInt(24 * 60)));
				r.setCreatedAt(at);
				r.setUpdatedAt(at);
				if (!place.getDishes().isEmpty()) {
					Dish d = place.getDishes().get(random.nextInt(place.getDishes().size()));
					r.getDishes().add(new DishRating(d.getName(), Math.clamp(rating + random.nextInt(2), 1, 5)));
				}
				r.setHelpfulCount(random.nextInt(6));
				reviews.save(r);
				place.setRatingSum(place.getRatingSum() + rating);
				place.setReviewCount(place.getReviewCount() + 1);
			}
		}
	}

	// ---------------------------------------------------------------- community

	private void seedCommunity(List<User> people, List<Place> all) {
		Map<String, Place> byName = new HashMap<>();
		all.forEach(p -> byName.put(p.getName(), p));
		Question q1 = question(people.get(4), "Où trouver un bon zaalouk végétarien près du Maarif ?", "Maarif", 33.5810, -7.6330, 30);
		say(q1, people.get(0), "Green Zaalouk, rue Normandie. Leur assiette zaalouk & taktouka est top.", byName.get("Green Zaalouk"), 25);
		say(q1, people.get(4), "Merci Salma, j'y vais ce midi !", null, 20);
		q1.setResolved(true);

		Question q2 = question(people.get(1), "Late-night food near Derb Sultan? Something open after midnight.", "Derb Sultan", 33.5750, -7.6060, 8);
		say(q2, people.get(3), "Snack Karim Nuit, open until 2am. Kefta sandwich for 20 dh.", byName.get("Snack Karim Nuit"), 7);

		Question q3 = question(people.get(2), "Who sells the best cornes de gazelle in Casa? Need 2 kg for a wedding.", "Habous", 33.5775, -7.6010, 3);
		say(q3, people.get(0), "La Corne de Gazelle in the Habous. Order a day before.", byName.get("La Corne de Gazelle"), 2);
		say(q3, people.get(4), "+1, and Riad du Thé next door for a mint tea while you wait.", byName.get("Riad du Thé"), 1);

		question(people.get(0), "Des huîtres fraîches pas trop chères sur la Corniche ?", "Ain Diab", 33.5950, -7.6700, 1);
	}

	private Question question(User author, String text, String area, double lat, double lng, int hoursAgo) {
		Question q = new Question(author, text, area, lat, lng);
		Instant at = Instant.now().minus(Duration.ofHours(hoursAgo));
		q.setCreatedAt(at);
		q.setLastMessageAt(at);
		return questions.save(q);
	}

	private void say(Question q, User author, String text, Place place, int hoursAgo) {
		Message m = new Message(q, author, text, place);
		Instant at = Instant.now().minus(Duration.ofHours(hoursAgo));
		m.setCreatedAt(at);
		messages.save(m);
		q.setMessageCount(q.getMessageCount() + 1);
		q.setLastMessageAt(at);
	}

	// ---------------------------------------------------------------- builders

	private User user(String username, String name, String bio, String city, String hash) {
		User u = new User(username, username + "@foodbook.demo", hash, name);
		u.setBio(bio);
		u.setCity(city);
		return u;
	}

	private record D(String name, double price) {
	}

	private static D dish(String name, double price) {
		return new D(name, price);
	}

	private Place place(String name, Category category, String cuisines, String neighborhood, String address,
						double lat, double lng, int price, List<OpeningHours> hours, String description, D... dishes) {
		Place p = new Place();
		p.setName(name);
		p.setCategory(category);
		p.getCuisines().addAll(Arrays.asList(cuisines.split(",")));
		p.setNeighborhood(neighborhood);
		p.setAddress(address);
		p.setCity(CITY);
		p.setLatitude(lat);
		p.setLongitude(lng);
		p.setPriceLevel(price);
		p.getHours().addAll(hours);
		p.setDescription(description);
		p.setVerified(true);
		for (D d : dishes) {
			p.getDishes().add(new Dish(d.name(), d.price()));
		}
		return p;
	}

	private static List<OpeningHours> every(String opens, String closes, DayOfWeek... closedDays) {
		Set<DayOfWeek> closed = Set.of(closedDays);
		List<OpeningHours> list = new ArrayList<>();
		for (DayOfWeek d : DayOfWeek.values()) {
			if (!closed.contains(d)) {
				list.add(OpeningHours.of(d, opens, closes));
			}
		}
		return list;
	}

	private static List<OpeningHours> concat(List<OpeningHours> a, List<OpeningHours> b) {
		List<OpeningHours> list = new ArrayList<>(a);
		list.addAll(b);
		return list;
	}

	private static final List<OpeningHours> LUNCH_DINNER =
			concat(every("12:00", "15:00", DayOfWeek.MONDAY), every("19:00", "23:30", DayOfWeek.MONDAY));
	private static final List<OpeningHours> LUNCH = every("12:00", "16:00", DayOfWeek.SUNDAY);
	private static final List<OpeningHours> LATE_LUNCH = every("11:30", "17:00");
	private static final List<OpeningHours> EARLY = every("06:00", "13:00");
	private static final List<OpeningHours> CAFE = every("07:30", "22:00");
	private static final List<OpeningHours> BAKERY = every("06:30", "20:30", DayOfWeek.FRIDAY);
	private static final List<OpeningHours> NOON_LATE = every("12:00", "00:30");
	private static final List<OpeningHours> NIGHT = every("19:00", "03:00");
	private static final List<OpeningHours> EVENING = every("16:00", "23:00");
	private static final List<OpeningHours> AFTERNOON_LATE = every("13:00", "01:00");
	private static final List<OpeningHours> MORNING_MARKET = every("07:00", "14:00", DayOfWeek.SUNDAY);
}
