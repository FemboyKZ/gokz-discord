JSON_Object CreateEmbed(Record record, int recordType)
{
	JSON_Object embed = new JSON_Object();
	JSON_Array fields = new JSON_Array();
	SetText(embed, "title", TitleField(recordType));
	fields.PushObject(PlayerField(record));
	fields.PushObject(ModeField(record));
	fields.PushObject(MapField(record));
	if (gCV_ShowCourse.BoolValue)
	{
		fields.PushObject(CourseField(record));
	}
	if (gCV_ShowRunTime.IntValue > 0)
	{
		fields.PushObject(RunTimeField(record));
	}
	if (gCV_ShowRank.BoolValue)
	{
		fields.PushObject(RankField(record));
	}
	if (gCV_ShowServer.BoolValue)
	{
		fields.PushObject(ServerField(record));
	}
	if (gCV_ShowThumbnail.BoolValue)
	{
		embed.SetObject("thumbnail", Thumbnail(record));
	}
	if (gCV_ShowTimestamp.BoolValue)
	{
		char timestamp[32];
		FormatTime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M:%S%z", record.timestamp);
		embed.SetString("timestamp", timestamp);
	}
	if (gCV_UseMoreStats.BoolValue && record.hasMoreStats)
	{
		JSON_Object moreStats = MoreStatsField(record);
		if (moreStats != null)
		{
			fields.PushObject(moreStats);
		}
	}
	embed.SetObject("fields", fields);
	char color[16];
	strcopy(color, sizeof(color), Color(recordType));
	embed.SetInt("color", StringToInt(color[1], 16));
	return embed;
}

static JSON_Object Field(const char[] name, const char[] value, bool inline)
{
	JSON_Object field = new JSON_Object();
	field.SetString("name", name);
	SetText(field, "value", value);
	field.SetBool("inline", inline);
	return field;
}

static JSON_Object PlayerField(Record record)
{
	char buffer[768];
	gKV_DiscordConfig.Rewind();
	gKV_DiscordConfig.JumpToKey("Player");
	gKV_DiscordConfig.GetString("url", buffer, sizeof(buffer), "https://steamcommunity.com/profiles/PLAYER_STEAM64");
	DiscordReplaceString(record, buffer, sizeof(buffer));

	char value[MAX_FIELD_VALUE_LENGTH];
	FormatEx(value, MAX_FIELD_VALUE_LENGTH, "[%s](%s)", record.playerName, buffer);
	return Field("Player", value, true);
}

static JSON_Object ModeField(Record record)
{
	return Field("Mode", gC_ModeNames[record.mode], true);
}

static JSON_Object MapField(Record record)
{
	char buffer[768];
	gKV_DiscordConfig.Rewind();
	gKV_DiscordConfig.JumpToKey("Map");

	gKV_DiscordConfig.GetString("url", buffer, sizeof(buffer));

	DiscordReplaceString(record, buffer, sizeof(buffer));

	char value[MAX_FIELD_VALUE_LENGTH];
	FormatEx(value, MAX_FIELD_VALUE_LENGTH, "[%s](%s)", record.mapName, buffer);
	return Field("Map", value, true);
}

static JSON_Object CourseField(Record record)
{
	if (record.course == 0) return Field("Course", "Main", true);
	else
	{
		char value[MAX_FIELD_VALUE_LENGTH];
		FormatEx(value, sizeof(value), "Bonus %i", record.course);
		return Field("Course", value, true);
	}
}

static JSON_Object Thumbnail(Record record)
{
	char url[2048];
	gKV_DiscordConfig.Rewind();
	gKV_DiscordConfig.JumpToKey("Thumbnail");

	gKV_DiscordConfig.GetString("url", url, sizeof(url));
	int height = gKV_DiscordConfig.GetNum("height");
	int width = gKV_DiscordConfig.GetNum("width");
	DiscordReplaceString(record, url, sizeof(url));
	JSON_Object thumbnail = new JSON_Object();
	thumbnail.SetString("url", url);
	thumbnail.SetInt("height", height);
	thumbnail.SetInt("width", width);
	return thumbnail;
}

static JSON_Object RunTimeField(Record record)
{
	char value[MAX_FIELD_VALUE_LENGTH];
	value = GOKZ_FormatTime(record.runTime);
	if (gCV_ShowTeleports.BoolValue && record.teleportsUsed != 0)
	{
		char teleports[16];
		Format(teleports, sizeof(teleports), " (%i %s)", record.teleportsUsed, record.teleportsUsed == 1 ? "TP" : "TPs");
		StrCat(value, MAX_FIELD_VALUE_LENGTH, teleports);
	}
	if (record.matchedLocal && gCV_ShowRunTime.IntValue >= 2)
	{
		if (!record.firstTime)
		{
			char improve[32];
			FormatEx(improve, sizeof(improve), "\n(%s%.2f NUB SPB)",
				record.pbDiff > 0.0 ? "+" : "", record.pbDiff);
			StrCat(value, MAX_FIELD_VALUE_LENGTH, improve);
		}
		if (!record.firstTimePro && record.teleportsUsed == 0)
		{
			char improve[32];
			FormatEx(improve, sizeof(improve), "\n(%s%.2f PRO SPB)",
				record.pbDiffPro > 0.0 ? "+" : "", record.pbDiffPro);
			StrCat(value, MAX_FIELD_VALUE_LENGTH, improve);
		}
	}
	return Field("Runtime", value, true);
}

static JSON_Object RankField(Record record)
{
	// Rank
	// Overall #1/2 (Global #12)
	// Pro #1/2 (Global #12)
	char value[MAX_FIELD_VALUE_LENGTH];
	if (record.matchedLocal)
	{
		Format(value, MAX_FIELD_VALUE_LENGTH, "Overall #%i/%i", record.rank, record.maxRank);
		char globalRank[32];
		// 0 means outside the top 100.
		if (record.matchedGlobal && record.rankOverallGlobal != 0)
		{
			FormatEx(globalRank, sizeof(globalRank), " (Global #%i)", record.rankOverallGlobal);
			StrCat(value, MAX_FIELD_VALUE_LENGTH, globalRank);
		}
		if (record.teleportsUsed == 0)
		{
			char proRank[32];
			FormatEx(proRank, sizeof(proRank), "\nPro #%i/%i", record.rankPro, record.maxRankPro);
			StrCat(value, MAX_FIELD_VALUE_LENGTH, proRank);
			if (record.matchedGlobal)
			{
				FormatEx(globalRank, sizeof(globalRank), " (Global #%i)", record.rankGlobal);
				StrCat(value, MAX_FIELD_VALUE_LENGTH, globalRank);
			}

		}
	}
	else if (record.matchedGlobal)
	{
		if (record.rankOverallGlobal != 0)
		{
			Format(value, MAX_FIELD_VALUE_LENGTH, "Overall Global #%i", record.rankOverallGlobal);
		}
		if (record.teleportsUsed == 0)
		{
			char proRank[32];
			FormatEx(proRank, sizeof(proRank), "%sPro Global #%i", value[0] ? "\n" : "", record.rankGlobal);
			StrCat(value, MAX_FIELD_VALUE_LENGTH, proRank);

		}
	}
	return Field("Rank", value, true);
}

static JSON_Object ServerField(Record record)
{
	// Max field length is 1024.
	char url[768];
	char name[256];
	gKV_DiscordConfig.Rewind();
	gKV_DiscordConfig.JumpToKey("Server");
	gKV_DiscordConfig.GetString("Name", name, sizeof(name));
	gKV_DiscordConfig.GetString("url", url, sizeof(url));

	char value[MAX_FIELD_VALUE_LENGTH];
	if (!url[0])
	{
		FormatEx(value, MAX_FIELD_VALUE_LENGTH, "%s", name);
	}
	else
	{
		FormatEx(value, MAX_FIELD_VALUE_LENGTH, "[%s](%s)", name, url);
	}

	DiscordReplaceString(record, value, sizeof(value));
	return Field("Server", value, false);
}

static char[] TitleField(int recordType)
{
	char title[256 * 4]; // Discord's limit in UTF-8 bytes
	Format(title, sizeof(title), "%T", gC_RecordType_Names[recordType], LANG_SERVER);

	return title;
}

static float Percent(int part, int total)
{
	return total == 0 ? 0.0 : float(part) / total * 100;
}

// Null when empty, Discord rejects empty fields.
static JSON_Object MoreStatsField(Record record)
{
	char value[MAX_FIELD_VALUE_LENGTH];
	char buffer[64];

	if (gCV_ShowPerfCount.BoolValue)
	{
		FormatEx(buffer, sizeof(buffer), "Perfect Bhops: %i/%i (%.2f%%)\n", record.perfCount, record.bhopCount, Percent(record.perfCount, record.bhopCount));
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	if (gCV_ShowStrafeCount.BoolValue)
	{
		FormatEx(buffer, sizeof(buffer), "Air Strafes: %i\n", record.strafeCount);
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	if (gCV_ShowAirTicks.BoolValue)
	{
		FormatEx(buffer, sizeof(buffer), "Air Time: %i tick%s (%s)\n", record.airTime, record.airTime <= 1 ? "" : "s", GOKZ_FormatTime(record.airTime * GetTickInterval()));
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	if (gCV_ShowAASync.BoolValue)
	{
		FormatEx(buffer, sizeof(buffer), "Air Accel Sync: %.2f%%%s", Percent(record.aaTime, record.airTime), gCV_ShowVelChangeSync.BoolValue ? " | " : "\n");
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	if (gCV_ShowVelChangeSync.BoolValue)
	{
		FormatEx(buffer, sizeof(buffer), "Vel Change Sync: %.2f%%\n", Percent(record.velChangeTime, record.airTime));
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	if (gCV_ShowOverlap.BoolValue)
	{
		FormatEx(buffer, sizeof(buffer), "Overlap: %i tick%s (%.2f%%)\n", record.overlap, record.overlap <= 1 ? "" : "s", Percent(record.overlap, record.airTime));
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	if (gCV_ShowDeadAir.BoolValue)
	{
		FormatEx(buffer, sizeof(buffer), "Dead Air: %i tick%s (%.2f%%)\n", record.deadAir, record.deadAir <= 1 ? "" : "s", Percent(record.deadAir, record.airTime));
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	if (gCV_ShowBadAngles.BoolValue)
	{
		FormatEx(buffer, sizeof(buffer), "Bad Angles: %i tick%s (%.2f%%)\n", record.badAngles, record.badAngles <= 1 ? "" : "s", Percent(record.badAngles, record.airTime));
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	if (gCV_ShowScrollStats.BoolValue)
	{
		float efficiency;
		int registeredScrolls = record.scrollStats[ScrollEff_RegisteredScrolls];
		int fastScrolls = record.scrollStats[ScrollEff_FastScrolls];
		int slowScrolls = record.scrollStats[ScrollEff_SlowScrolls];
		int timingTotal = record.scrollStats[ScrollEff_TimingTotal];
		int timingSamples = record.scrollStats[ScrollEff_TimingSamples];
		int badScrolls = fastScrolls + slowScrolls;
		if (registeredScrolls + badScrolls == 0)
		{
			efficiency = 0.0;
		}
		else
		{
			efficiency = registeredScrolls / (float(registeredScrolls) + (float(badScrolls) / 1.5)) * 100.0;
		}
		float timingOffset = (timingSamples == 0) ? 0.0 : timingTotal / float(timingSamples);
		FormatEx(buffer, sizeof(buffer), "Scroll Efficiency: %.2f%% | Average Timing: %s%.2f\n", efficiency, timingOffset >= 0.0 ? "+" : "", timingOffset);
		StrCat(value, MAX_FIELD_VALUE_LENGTH, buffer);
	}
	return value[0] ? Field("More Stats", value, false) : null;
}

static char[] Color(int recordType)
{
	char buffer[64];
	gKV_DiscordConfig.Rewind();
	gKV_DiscordConfig.JumpToKey("EmbedColors");

	gKV_DiscordConfig.GetString(gC_RecordType_Names[recordType], buffer, sizeof(buffer));
	return buffer;
}
