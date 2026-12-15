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

/// Malayalam script for each nakshatra (as in the server's seeder), keyed
/// by Sanskrit name.
const Map<String, String> _malayalamScript = {
  'ashwini': 'അശ്വതി',
  'bharani': 'ഭരണി',
  'krittika': 'കാർത്തിക',
  'rohini': 'രോഹിണി',
  'mrigashira': 'മകയിരം',
  'ardra': 'തിരുവാതിര',
  'punarvasu': 'പുനർതം',
  'pushya': 'പൂയം',
  'ashlesha': 'ആയില്യം',
  'magha': 'മകം',
  'purva phalguni': 'പൂരം',
  'uttara phalguni': 'ഉത്രം',
  'hasta': 'അത്തം',
  'chitra': 'ചിത്തിര',
  'swati': 'ചോതി',
  'vishakha': 'വിശാഖം',
  'anuradha': 'അനിഴം',
  'jyeshtha': 'തൃക്കേട്ട',
  'mula': 'മൂലം',
  'purva ashadha': 'പൂരാടം',
  'uttara ashadha': 'ഉത്രാടം',
  'shravana': 'തിരുവോണം',
  'dhanishta': 'അവിട്ടം',
  'shatabhisha': 'ചതയം',
  'purva bhadrapada': 'പൂരുരുട്ടാതി',
  'uttara bhadrapada': 'ഉത്രട്ടാതി',
  'revati': 'രേവതി',
};

/// Returns the nakshatra in Malayalam script for a Sanskrit name
/// (Shravana) or its Malayalam name in English (Thiruvonam), or null.
String? malayalamScriptNakshatra(String? name) {
  if (name == null) return null;
  final key = name.trim().toLowerCase();
  final direct = _malayalamScript[key];
  if (direct != null) return direct;
  for (final entry in _malayalamNakshatraNames.entries) {
    if (entry.value.toLowerCase() == key) return _malayalamScript[entry.key];
  }
  return null;
}

/// The name to show: Malayalam script from the server, else from the
/// table above, else the name as given.
String? nakshatraForDisplay({String? malayalam, String? name}) {
  if (malayalam != null && malayalam.trim().isNotEmpty) return malayalam;
  return malayalamScriptNakshatra(name) ?? name;
}

/// Returns the Malayalam-style English name for a nakshatra name sent by
/// the server. Names it does not recognise are returned unchanged.
String? malayalamNakshatraName(String? name) {
  if (name == null) return null;
  return _malayalamNakshatraNames[name.trim().toLowerCase()] ?? name;
}
