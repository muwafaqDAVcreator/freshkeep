// Server-side validation for every resource. The Flutter app validates too,
// but the server never trusts the client.

const isStr = (v, min = 1, max = 200) => typeof v === 'string' && v.trim().length >= min && v.trim().length <= max;
const isNum = (v, min = 0, max = 1e6) => typeof v === 'number' && Number.isFinite(v) && v >= min && v <= max;
const isDate = (v) => typeof v === 'string' && !Number.isNaN(Date.parse(v));
const isStrList = (v) => Array.isArray(v) && v.every((x) => typeof x === 'string');
const oneOf = (v, list) => list.includes(v);

const PANTRY_LOCATIONS = ['Fridge', 'Freezer', 'Pantry'];
const PANTRY_CATEGORIES = ['Dairy', 'Meat & Fish', 'Fruit & Veg', 'Bakery', 'Grains', 'Canned', 'Drinks', 'Snacks', 'Spices', 'Other'];
const MEAL_TYPES = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

const rules = {
  pantry(b) {
    const e = {};
    if (!isStr(b.name, 1, 80)) e.name = 'Name is required (max 80 chars)';
    if (!oneOf(b.category, PANTRY_CATEGORIES)) e.category = 'Invalid category';
    if (!oneOf(b.location, PANTRY_LOCATIONS)) e.location = 'Invalid storage location';
    if (!isNum(b.quantity, 0, 100000)) e.quantity = 'Quantity must be a positive number';
    if (!isStr(b.unit, 1, 20)) e.unit = 'Unit is required';
    if (!isDate(b.expiryDate)) e.expiryDate = 'Expiry date must be a valid date';
    if (b.notes != null && typeof b.notes !== 'string') e.notes = 'Notes must be text';
    return e;
  },
  recipes(b) {
    const e = {};
    if (!isStr(b.title, 2, 100)) e.title = 'Title is required (2-100 chars)';
    if (!isStrList(b.ingredients) || b.ingredients.length === 0) e.ingredients = 'At least one ingredient is required';
    if (!isStrList(b.steps) || b.steps.length === 0) e.steps = 'At least one step is required';
    if (!isNum(b.prepMinutes, 1, 1440)) e.prepMinutes = 'Prep time must be 1-1440 minutes';
    if (!isNum(b.servings, 1, 100)) e.servings = 'Servings must be 1-100';
    if (b.tags != null && !isStrList(b.tags)) e.tags = 'Tags must be a list of text';
    if (b.favourite != null && typeof b.favourite !== 'boolean') e.favourite = 'Favourite must be true/false';
    return e;
  },
  shopping(b) {
    const e = {};
    if (!isStr(b.name, 1, 80)) e.name = 'Name is required';
    if (!isNum(b.quantity, 0, 100000)) e.quantity = 'Quantity must be a positive number';
    if (!isStr(b.unit, 1, 20)) e.unit = 'Unit is required';
    if (typeof b.checked !== 'boolean') e.checked = 'Checked must be true/false';
    return e;
  },
  meals(b) {
    const e = {};
    if (!isDate(b.date)) e.date = 'Date must be valid';
    if (!oneOf(b.mealType, MEAL_TYPES)) e.mealType = 'Invalid meal type';
    if (!isStr(b.title, 1, 100)) e.title = 'Title is required';
    if (b.recipeId != null && typeof b.recipeId !== 'string') e.recipeId = 'recipeId must be text';
    return e;
  },
};

function validate(resource, body) {
  if (!body || typeof body !== 'object') return { _: 'Body must be a JSON object' };
  const e = rules[resource](body);
  if (!isStr(body.id, 1, 64)) e.id = 'id is required';
  if (!isNum(body.updatedAt, 0, 1e15)) e.updatedAt = 'updatedAt (ms timestamp) is required';
  return e;
}

// Only keep known fields so clients cannot inject arbitrary data.
const FIELDS = {
  pantry: ['name', 'category', 'location', 'quantity', 'unit', 'expiryDate', 'notes'],
  recipes: ['title', 'description', 'ingredients', 'steps', 'prepMinutes', 'servings', 'tags', 'favourite'],
  shopping: ['name', 'quantity', 'unit', 'category', 'checked'],
  meals: ['date', 'mealType', 'title', 'recipeId', 'notes'],
};

function pick(resource, body) {
  const out = { id: body.id, updatedAt: body.updatedAt };
  FIELDS[resource].forEach((f) => {
    if (body[f] !== undefined) out[f] = body[f];
  });
  return out;
}

module.exports = { validate, pick };
