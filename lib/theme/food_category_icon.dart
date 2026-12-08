import 'package:flutter/material.dart';

import '../models/food_item.dart';

extension FoodCategoryIcon on FoodCategory {
  IconData get icon => switch (this) {
    FoodCategory.fruit => Icons.apple_outlined,
    FoodCategory.vegetable => Icons.eco_outlined,
    FoodCategory.meat => Icons.kebab_dining_outlined,
    FoodCategory.seafood => Icons.set_meal_outlined,
    FoodCategory.dairy => Icons.egg_alt_outlined,
    FoodCategory.grain => Icons.bakery_dining_outlined,
    FoodCategory.beverage => Icons.local_drink_outlined,
    FoodCategory.snack => Icons.cookie_outlined,
    FoodCategory.other => Icons.kitchen_outlined,
  };
}
