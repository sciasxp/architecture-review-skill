fun keep(prefs: SharedPreferences, token: String) { prefs.edit().putString("auth_token", token).apply() }
fun open(intent: Intent): String? = intent.getStringExtra("note_id")
val client = OkHttpClient.Builder().build()
