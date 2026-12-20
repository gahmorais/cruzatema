# WorkManager 2.7.0 (pulled in by google_mobile_ads) brings Room 2.2.5, whose
# rule keeps only the database class. In R8 full mode that strips the
# WorkDatabase_Impl constructor, which Room creates by reflection, and the app
# crashes on launch ("Failed to create an instance of
# androidx.work.impl.WorkDatabase"). Found in Retro 99.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
