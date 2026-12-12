/// The 10 meals the on-phone model recognizes, and what to buy for each.
///
/// The `key` must match a line in assets/models/meal_labels.txt (written by
/// ml/train.py). Each ingredient's `search` text is matched against the
/// Products table (English name, Arabic name and tags), so keep it to words
/// that really appear in product names.
class MealIngredient {
  final String name; // shown to the user
  final String search; // text searched in Products

  const MealIngredient(this.name, this.search);
}

class Meal {
  final String key;
  final String english;
  final String arabic;
  final List<MealIngredient> ingredients;

  const Meal(this.key, this.english, this.arabic, this.ingredients);
}

const meals = <String, Meal>{
  'mahshi': Meal('mahshi', 'Mahshi', 'محشي', [
    MealIngredient('Rice', 'Egyptian Wide Grain Rice'),
    MealIngredient('Grape leaves', 'Grape Leaves'),
    MealIngredient('Zucchini', 'Zucchini'),
    MealIngredient('Eggplant', 'Eggplant'),
    MealIngredient('Cabbage', 'Cabbage'),
    MealIngredient('Tomatoes', 'Tomatoes'),
    MealIngredient('Onion', 'Onion'),
    MealIngredient('Dill', 'Dill'),
    MealIngredient('Parsley', 'Parsley'),
    MealIngredient('Ghee', 'Ghee'),
  ]),
  'koshari': Meal('koshari', 'Koshari', 'كشري', [
    MealIngredient('Rice', 'Egyptian Wide Grain Rice'),
    MealIngredient('Lentils', 'Lentil'),
    MealIngredient('Elbow pasta', 'Elbow Pasta'),
    MealIngredient('Vermicelli', 'Vermicelli'),
    MealIngredient('Chickpeas', 'Chickpeas'),
    MealIngredient('Tomatoes', 'Tomatoes'),
    MealIngredient('Onion', 'Onion'),
    MealIngredient('Garlic', 'Garlic'),
    MealIngredient('Vinegar', 'Vinegar'),
    MealIngredient('Hot sauce', 'Hot Sauce'),
  ]),
  'molokhia': Meal('molokhia', 'Molokhia', 'ملوخية', [
    MealIngredient('Molokhia', 'Molokhia'),
    MealIngredient('Garlic', 'Garlic'),
    MealIngredient('Coriander', 'Coriander'),
    MealIngredient('Ghee', 'Ghee'),
    MealIngredient('Rice', 'Egyptian Wide Grain Rice'),
  ]),
  'ful_medames': Meal('ful_medames', 'Ful medames', 'فول مدمس', [
    MealIngredient('Fava beans', 'Fava Beans'),
    MealIngredient('Lemon', 'Lemon'),
    MealIngredient('Tomatoes', 'Tomatoes'),
    MealIngredient('Onion', 'Onion'),
    MealIngredient('Garlic', 'Garlic'),
    MealIngredient('Green chili', 'Green Chili'),
  ]),
  'tameya': Meal('tameya', "Ta'meya", 'طعمية', [
    MealIngredient('Falafel mix', 'Falafel'),
    MealIngredient('Fava beans', 'Fava Beans'),
    MealIngredient('Parsley', 'Parsley'),
    MealIngredient('Dill', 'Dill'),
    MealIngredient('Coriander', 'Coriander'),
    MealIngredient('Onion', 'Onion'),
    MealIngredient('Garlic', 'Garlic'),
    MealIngredient('Sesame', 'Sesame'),
  ]),
  'fattah': Meal('fattah', 'Fattah', 'فتة', [
    MealIngredient('Rice', 'Egyptian Wide Grain Rice'),
    MealIngredient('Garlic', 'Garlic'),
    MealIngredient('Vinegar', 'Vinegar'),
    MealIngredient('Tomatoes', 'Tomatoes'),
    MealIngredient('Ghee', 'Ghee'),
  ]),
  'macarona_bechamel': Meal('macarona_bechamel', 'Macarona bechamel', 'مكرونة بشاميل', [
    MealIngredient('Penne pasta', 'Penne'),
    MealIngredient('Milk', 'Milk'),
    MealIngredient('Butter', 'Butter'),
    MealIngredient('Onion', 'Onion'),
    MealIngredient('Tomatoes', 'Tomatoes'),
    MealIngredient('Eggs', 'Eggs'),
  ]),
  'hawawshi': Meal('hawawshi', 'Hawawshi', 'حواوشي', [
    MealIngredient('Onion', 'Onion'),
    MealIngredient('Bell peppers', 'Bell Peppers'),
    MealIngredient('Green chili', 'Green Chili'),
    MealIngredient('Tomatoes', 'Tomatoes'),
    MealIngredient('Parsley', 'Parsley'),
  ]),
  'mesaqaa': Meal('mesaqaa', "Mesaqa'a", 'مسقعة', [
    MealIngredient('Eggplant', 'Eggplant'),
    MealIngredient('Tomatoes', 'Tomatoes'),
    MealIngredient('Bell peppers', 'Bell Peppers'),
    MealIngredient('Onion', 'Onion'),
    MealIngredient('Garlic', 'Garlic'),
    MealIngredient('Green chili', 'Green Chili'),
  ]),
  'feteer': Meal('feteer', 'Feteer meshaltet', 'فطير مشلتت', [
    MealIngredient('Ghee', 'Ghee'),
    MealIngredient('Butter', 'Butter'),
    MealIngredient('Milk', 'Milk'),
    MealIngredient('Eggs', 'Eggs'),
    MealIngredient('White cheese', 'White Cheese'),
  ]),
};
