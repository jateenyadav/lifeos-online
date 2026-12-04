"""Builds foods-in.json: common Indian (and everyday) foods, approximate values per serving.
Home recipes vary a lot, so the app shows these as estimates the user can edit.
Columns: id, name, group, serving, grams, kcal, protein g, carbs g, fat g."""
import json, pathlib, re

ROWS = """
Breads|Roti / chapati (plain)|1 medium|40|105|3.1|18|2.4
Breads|Roti with ghee|1 medium|45|150|3.1|18|7
Breads|Plain paratha|1|60|200|4|26|9
Breads|Aloo paratha|1|110|290|6|38|13
Breads|Paneer paratha|1|120|320|11|30|17
Breads|Missi roti|1|50|140|5|20|4.5
Breads|Bajra roti|1|50|130|3.5|22|3
Breads|Makki roti|1|55|150|3|24|5
Breads|Thepla|1|40|120|3|16|5
Breads|Naan|1|90|260|8|45|5
Breads|Butter naan|1|100|320|8|45|11
Breads|Puri|1|25|100|1.8|11|5.5
Breads|Bhatura|1|80|300|6|38|14
Breads|White bread|1 slice|25|67|2.2|12.5|0.8
Breads|Brown bread|1 slice|27|70|3|12|1
Rice|Steamed rice|1 cup cooked|160|205|4.2|45|0.4
Rice|Jeera rice|1 cup|170|250|4.5|45|6
Rice|Veg pulao|1 cup|180|260|5|42|8
Rice|Veg biryani|1 plate|250|400|9|60|13
Rice|Chicken biryani|1 plate|300|550|25|65|20
Rice|Curd rice|1 cup|200|230|7|35|6
Rice|Khichdi|1 bowl|200|230|8|38|5
Rice|Pongal|1 bowl|200|300|8|40|12
Breakfast|Poha|1 plate|150|250|5|40|8
Breakfast|Upma|1 plate|180|250|6|35|9
Breakfast|Dalia|1 bowl|200|180|6|32|3
Breakfast|Besan chilla|1|80|150|7|15|7
Breakfast|Moong dal chilla|1|80|130|8|16|4
Breakfast|Oats (dry)|40 g|40|150|5|27|2.7
Breakfast|Cornflakes with milk|1 bowl|180|200|6|36|4
Breakfast|Idli|1|40|58|2|12|0.2
Breakfast|Plain dosa|1|90|170|4|28|5
Breakfast|Masala dosa|1|180|380|7|50|16
Breakfast|Medu vada|1|50|140|4|13|8
Breakfast|Uttapam|1|120|220|6|34|6
Breakfast|Coconut chutney|2 tbsp|30|70|1|3|6.5
Dal & curry|Dal tadka|1 katori|150|180|9|22|6
Dal & curry|Plain dal (moong / arhar)|1 katori|150|140|8|20|3
Dal & curry|Dal makhani|1 katori|150|280|10|24|16
Dal & curry|Rajma|1 katori|150|210|10|28|6
Dal & curry|Chole|1 katori|150|240|10|30|8
Dal & curry|Kadhi pakora|1 katori|150|200|6|15|13
Dal & curry|Sambar|1 katori|150|130|6|18|4
Dal & curry|Palak paneer|1 katori|150|260|12|10|19
Dal & curry|Paneer butter masala|1 katori|150|360|13|14|28
Dal & curry|Matar paneer|1 katori|150|280|12|14|19
Dal & curry|Paneer bhurji|1 katori|120|280|16|7|21
Dal & curry|Aloo sabzi (dry)|1 katori|120|170|2.5|22|8
Dal & curry|Aloo gobi|1 katori|130|160|4|18|8
Dal & curry|Bhindi sabzi|1 katori|120|140|3|12|9
Dal & curry|Mixed veg|1 katori|150|150|4|16|8
Dal & curry|Baingan bharta|1 katori|150|140|3|12|9
Dal & curry|Lauki sabzi|1 katori|150|90|2|10|5
Dal & curry|Soya chunks curry|1 katori|150|220|18|16|9
Non-veg|Egg curry|2 eggs + gravy|220|260|14|8|19
Non-veg|Chicken curry|1 bowl|200|320|28|8|19
Non-veg|Butter chicken|1 bowl|200|450|28|12|32
Non-veg|Chicken tikka|6 pieces|150|250|35|5|10
Non-veg|Tandoori chicken|2 pieces|200|300|35|4|16
Non-veg|Fish curry|1 bowl|200|260|24|7|15
Non-veg|Mutton curry|1 bowl|200|420|28|8|30
Non-veg|Chicken breast (cooked)|100 g|100|165|31|0|3.6
Protein|Boiled egg|1|50|78|6.3|0.6|5.3
Protein|Egg white|1|33|17|3.6|0.2|0.1
Protein|Omelette|2 eggs|120|190|13|2|14
Protein|Paneer|100 g|100|265|18|1.2|21
Protein|Soya chunks (dry)|50 g|50|170|26|16|0.3
Protein|Whey protein|1 scoop|30|120|24|3|1.5
Protein|Sprouts chaat|1 bowl|100|120|8|20|1
Protein|Roasted chana|30 g|30|110|6|18|1.5
Protein|Peanut butter|1 tbsp|16|95|4|3|8
Dairy|Curd / dahi|1 katori|150|95|5.2|7|5
Dairy|Raita|1 katori|150|80|4|6|4
Dairy|Toned milk|1 glass (250 ml)|250|145|7.8|11.8|7.5
Dairy|Full cream milk|1 glass (250 ml)|250|225|8|12|15
Dairy|Buttermilk / chaas|1 glass|250|45|2.5|4|2
Dairy|Sweet lassi|1 glass|250|250|7|38|8
Drinks|Chai with sugar|1 cup|150|90|2.5|13|3
Drinks|Coffee with milk and sugar|1 cup|150|100|3|14|3.5
Drinks|Black coffee|1 cup|200|5|0.3|0|0
Drinks|Diet Coke / Coke Zero|1 can (330 ml)|330|1|0|0|0
Drinks|Cola|1 can (330 ml)|330|140|0|35|0
Drinks|Orange juice (fresh)|1 glass (250 ml)|250|110|1.7|26|0.5
Drinks|Sugarcane juice|1 glass (250 ml)|250|180|0|45|0
Drinks|Coconut water|1 glass (250 ml)|250|45|1.8|9|0.5
Drinks|Nimbu pani with sugar|1 glass|250|60|0|15|0
Drinks|Beer|1 can (330 ml)|330|150|1.6|13|0
Fruit|Banana|1 medium|118|105|1.3|27|0.4
Fruit|Apple|1 medium|180|95|0.5|25|0.3
Fruit|Mango|1 cup sliced|165|100|1.4|25|0.6
Fruit|Orange|1|130|62|1.2|15|0.2
Fruit|Papaya|1 cup|145|60|0.7|15|0.4
Fruit|Watermelon|1 cup|150|46|0.9|11.5|0.2
Fruit|Grapes|1 cup|150|104|1.1|27|0.2
Fruit|Guava|1|100|68|2.6|14|1
Fruit|Dates|2 pieces|16|45|0.4|12|0
Snacks|Samosa|1|90|260|4|28|15
Snacks|Kachori|1|60|190|4|20|11
Snacks|Pakora|5 pieces|75|220|5|20|13
Snacks|Bread pakora|1|90|250|6|26|13
Snacks|Aloo tikki|1|70|150|2.5|18|8
Snacks|Pav bhaji|1 plate (2 pav)|300|450|10|60|19
Snacks|Vada pav|1|130|290|6|40|12
Snacks|Dhokla|4 pieces|100|160|6|24|4
Snacks|Bhel puri|1 plate|120|250|6|40|8
Snacks|Pani puri|6 pieces|120|200|4|32|7
Snacks|Veg momos (steamed)|6 pieces|150|240|7|38|6
Snacks|Chicken momos (steamed)|6 pieces|150|280|15|32|9
Snacks|Maggi noodles|1 pack|70|350|8|50|14
Snacks|Namkeen / bhujia|30 g|30|160|4|14|10
Snacks|Potato chips|30 g|30|160|2|15|10
Snacks|Marie biscuits|3|20|90|1.5|15|2.5
Snacks|Roasted makhana|30 g|30|110|3|20|1.5
Snacks|Peanuts|30 g|30|170|7.5|5|14
Snacks|Almonds|10 pieces|12|70|2.5|2.5|6
Fast food|Veg burger|1|150|340|9|45|13
Fast food|Chicken burger|1|180|450|22|42|21
Fast food|Pizza slice (cheese)|1 slice|110|270|11|32|10
Fast food|French fries|medium|115|340|4|44|16
Fast food|Grilled veg sandwich|1|150|280|8|36|11
Fast food|Paneer kathi roll|1|200|450|15|45|22
Fast food|Chicken roll|1|200|420|20|42|18
Fast food|Veg chowmein|1 plate|250|400|10|55|15
Fast food|Veg fried rice|1 plate|250|380|8|58|12
Fast food|Veg manchurian (gravy)|1 bowl|200|300|6|30|17
Fast food|Chicken shawarma|1|250|450|25|40|20
Fast food|Litti chokha|2 litti|220|400|12|55|15
Sweets|Gulab jamun|1|40|150|2|22|6
Sweets|Rasgulla|1|50|110|2.5|22|1.5
Sweets|Jalebi|2 pieces|50|200|1.5|30|9
Sweets|Kheer|1 katori|150|230|6|32|8
Sweets|Gajar halwa|1 katori|125|300|5|38|15
Sweets|Besan ladoo|1|40|180|3.5|20|10
Sweets|Barfi|1 piece|30|140|3|18|6
Sweets|Ice cream|1 scoop|70|140|2.5|16|7.5
Sweets|Dark chocolate|20 g|20|110|1.5|9|8
Sweets|Milk chocolate|25 g|25|135|2|15|7.5
Extras|Green salad|1 bowl|150|30|1.5|6|0.2
Extras|Papad (roasted)|1|12|40|2.5|7|0.3
Extras|Pickle|1 tbsp|15|40|0.3|1|4
Extras|Ghee|1 tsp|5|45|0|0|5
Extras|Butter|1 tsp|5|36|0|0|4
Extras|Sugar|1 tsp|4|16|0|4|0
"""

def slug(name):
    return "in:" + re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")

foods = []
for line in ROWS.strip().splitlines():
    group, name, serving, grams, kcal, p, c, f = line.split("|")
    foods.append({"id": slug(name), "name": name, "group": group, "serving": serving,
                  "grams": float(grams), "kcal": float(kcal), "proteinG": float(p),
                  "carbsG": float(c), "fatG": float(f)})
ids = [x["id"] for x in foods]
assert len(ids) == len(set(ids)), "duplicate ids"
out = pathlib.Path(__file__).with_name("foods-in.json")
out.write_text(json.dumps({"note": "Approximate values per serving. Home recipes vary; users can edit.", "foods": foods}, indent=0, ensure_ascii=False))
print(len(foods), "foods ->", out)
