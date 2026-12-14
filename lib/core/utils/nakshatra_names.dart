/// The backend stores nakshatras under their Sanskrit names (Shravana,
/// Ashwini, ...). Devotees in Kerala know them by their Malayalam names, so
/// the app shows the Malayalam name typed in English (Thiruvonam, Ashwathy).
const Map<String, String> _malayalamNakshatraNames = {
  'ashwini': 'Ashwathy',
  'bharani': 'Bharani',
  'krittika': 'Karthika',
  'rohini': 'Rohini',
  'mrigashira': 'Makayiram',
  'ardra': 'Thiruvathira',
  'punarvasu': 'Punartham',
  'pushya': 'Pooyam',
  'ashlesha': 'Ayilyam',
  'magha': 'Makam',
  'purva phalguni': 'Pooram',
  'uttara phalguni': 'Uthram',
  'hasta': 'Atham',
  'chitra': 'Chithira',
  'swati': 'Chothi',
  'vishakha': 'Vishakham',
  'anuradha': 'Anizham',
  'jyeshtha': 'Thrikketta',
  'mula': 'Moolam',
  'purva ashadha': 'Pooradam',
  'uttara ashadha': 'Uthradam',
  'shravana': 'Thiruvonam',
  'dhanishta': 'Avittam',
  'shatabhisha': 'Chathayam',
  'purva bhadrapada': 'Pooruruttathi',
  'uttara bhadrapada': 'Uthrattathi',
  'revati': 'Revathi',
};

/// Returns the Malayalam-style English name for a nakshatra name sent by
/// the server. Names it does not recognise are returned unchanged.
String? malayalamNakshatraName(String? name) {
  if (name == null) return null;
  return _malayalamNakshatraNames[name.trim().toLowerCase()] ?? name;
}
