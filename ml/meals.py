"""The 10 meals the model recognizes, and the web searches used to collect photos.

The order here is the model's label order (written to assets/models/meal_labels.txt).
"""

MEALS = [
    {"key": "mahshi", "queries": ["محشي مصري", "egyptian mahshi stuffed vegetables", "محشي كرنب", "محشي ورق عنب مصري", "mahshi plate"]},
    {"key": "koshari", "queries": ["كشري مصري", "egyptian koshari", "koshary plate", "طبق كشري"]},
    {"key": "molokhia", "queries": ["ملوخية مصرية", "egyptian molokhia", "molokhia soup bowl", "طبق ملوخية"]},
    {"key": "ful_medames", "queries": ["فول مدمس", "ful medames egyptian", "foul medames plate", "طبق فول بالزيت"]},
    {"key": "tameya", "queries": ["طعمية مصرية", "egyptian taameya", "egyptian falafel taameya plate", "طعمية سخنة"]},
    {"key": "fattah", "queries": ["فتة مصرية باللحمة", "egyptian fattah", "fatta egyptian rice bread meat", "فتة عيد الاضحى"]},
    {"key": "macarona_bechamel", "queries": ["مكرونة بشاميل", "macarona bechamel", "egyptian pasta bechamel", "صينية مكرونة بشاميل"]},
    {"key": "hawawshi", "queries": ["حواوشي", "hawawshi egyptian", "hawawshi bread meat", "حواوشي اسكندراني"]},
    {"key": "mesaqaa", "queries": ["مسقعة مصرية", "egyptian mesaqaa", "egyptian moussaka eggplant", "مسقعة باذنجان"]},
    {"key": "feteer", "queries": ["فطير مشلتت", "feteer meshaltet", "egyptian feteer", "فطير مشلتت فلاحي"]},
]
