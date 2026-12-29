#pragma newdecls required
#pragma dynamic 32768
#pragma semicolon 1

#include <sourcemod>

#include <SteamWorks>
#include <json>
#include <gokz/core>
#include <autoexecconfig>

#undef REQUIRE_EXTENSIONS
#undef REQUIRE_PLUGIN

#include <gokz/localranks>
#include <gokz/global>
#include <more-stats>

#define REQUIRE_EXTENSIONS
#define REQUIRE_PLUGIN

#include "gokz-discord/record.sp"
#include "gokz-discord/globals.sp"
#include "gokz-discord/helpers.sp"
#include "gokz-discord/gokz-forwards.sp"
#include "gokz-discord/embeds.sp"

public Plugin myinfo =
{
	name = "GOKZ Discord",
	author = "zer0.k, jvnipers",
	description = "Discord module for GOKZ",
	version = "0.3.0",
	url = "https://github.com/FemboyKZ/gokz-discord"
};

public void OnPluginStart()
{
	LoadTranslations("gokz-discord.phrases");
	CreateConVars();

	gA_Records = new ArrayList(sizeof(Record));

	InitAnnounceTimer();
	RegAdminCmd("sm_testdiscord", DiscordInit, ADMFLAG_ROOT, "Announce a fake record.");
}

static void CreateConVars()
{
	AutoExecConfig_SetFile("gokz-discord", "sourcemod/gokz");
	AutoExecConfig_SetCreateFile(true);

	gCV_UseLocalRank = AutoExecConfig_CreateConVar("gokz_discord_use_local", "1", "Whether local ranking is used.", _, true, 0.0, true, 1.0);
	gCV_UseGlobalRank = AutoExecConfig_CreateConVar("gokz_discord_use_global", "1", "Whether global ranking is used.", _, true, 0.0, true, 1.0);
	gCV_AnnounceBonus = AutoExecConfig_CreateConVar("gokz_discord_announce_bonus", "1", "Whether bonus runs are announced.", _, true, 0.0, true, 1.0);
	gCV_ProOnly = AutoExecConfig_CreateConVar("gokz_discord_pro_only", "0", "Only announce pro runs", _, true, 0.0, true, 1.0);

	gCV_MinRankGlobal = AutoExecConfig_CreateConVar("gokz_discord_min_rank_global", "20", "Minimum rank for top time announcement (Global)", _, true, 1.0);
	gCV_MinRankLocal = AutoExecConfig_CreateConVar("gokz_discord_min_rank_local", "10", "Minimum rank for top time announcement (Local)", _, true, 1.0);
	gCV_MinRecordType = AutoExecConfig_CreateConVar("gokz_discord_min_record_type", "5", "Minimum record type for announcement (1 = Local Nub PB, 2 = Local Pro PB, 3 = Local Nub Top, 4 = Local Pro Top, 5 = Global Nub Top, 6 = Global Pro Top, 7 = Nub SR, 8 = Pro SR, 9 = Nub WR, 10 = Pro WR)", _, true, 1.0, true, float(RecordType_GlobalProWR));

	gCV_ShowCourse = AutoExecConfig_CreateConVar("gokz_discord_show_course", "1", "Show course id in the announcement", _, true, 0.0, true, 1.0);
	gCV_ShowRunTime = AutoExecConfig_CreateConVar("gokz_discord_show_run_time", "2", "Show run time in the announcement (0 = Disabled, 1 = Enable without Local PB Diff, 2 = Enable with Local PB Diff)", _, true, 0.0, true, 2.0);
	gCV_ShowThumbnail = AutoExecConfig_CreateConVar("gokz_discord_show_thumbnail", "1", "Show thumbnail in the announcement", _, true, 0.0, true, 1.0);
	gCV_ShowRank = AutoExecConfig_CreateConVar("gokz_discord_show_rank", "1", "Show rank in the announcement", _, true, 0.0, true, 1.0);
	gCV_ShowServer = AutoExecConfig_CreateConVar("gokz_discord_show_server", "1", "Show server in the announcement", _, true, 0.0, true, 1.0);
	gCV_ShowTeleports = AutoExecConfig_CreateConVar("gokz_discord_show_teleports", "1", "Show teleport count in the announcement", _, true, 0.0, true, 1.0);
	gCV_ShowTimestamp = AutoExecConfig_CreateConVar("gokz_discord_show_timestamp", "1", "Show timestamp in the announcement", _, true, 0.0, true, 1.0);

	gCV_UseMoreStats = AutoExecConfig_CreateConVar("gokz_discord_use_morestats", "1", "Whether more-stats statistics are used.", _, true, 0.0, true, 1.0);
	gCV_ShowStrafeCount = AutoExecConfig_CreateConVar("gokz_discord_show_strafecount", "1", "Show strafe count in the announcement (more-stats)", _, true, 0.0, true, 1.0);
	gCV_ShowPerfCount = AutoExecConfig_CreateConVar("gokz_discord_show_perfcount", "1", "Show perfect bhops statistics in the announcement (more-stats)", _, true, 0.0, true, 1.0);
	gCV_ShowAirTicks = AutoExecConfig_CreateConVar("gokz_discord_show_airtime", "1", "Show airtime in the announcement (more-stats)", _, true, 0.0, true, 1.0);
	gCV_ShowAASync = AutoExecConfig_CreateConVar("gokz_discord_show_sync_airaccel", "1", "Show air accelerate statistics in the announcement (more-stats)", _, true, 0.0, true, 1.0);
	gCV_ShowVelChangeSync = AutoExecConfig_CreateConVar("gokz_discord_show_sync_velchange", "1", "Show air velocity change statistics in the announcement (more-stats)", _, true, 0.0, true, 1.0);
	gCV_ShowOverlap = AutoExecConfig_CreateConVar("gokz_discord_show_overlap", "1", "Show overlap airstrafe statistics in the announcement (more-stats)", _, true, 0.0, true, 1.0);
	gCV_ShowDeadAir = AutoExecConfig_CreateConVar("gokz_discord_show_deadair", "1", "Show dead airstrafe statistics in the announcement (more-stats)", _, true, 0.0, true, 1.0);
	gCV_ShowBadAngles = AutoExecConfig_CreateConVar("gokz_discord_show_badangles", "1", "Show bad angles airstrafe statistics in the announcement (more-stats)", _, true, 0.0, true, 1.0);
	gCV_ShowScrollStats = AutoExecConfig_CreateConVar("gokz_discord_show_scrollstats", "1", "Show scroll statistics in the announcement (more-stats)", _, true, 0.0, true, 1.0);

	AutoExecConfig_ExecuteFile();
	AutoExecConfig_CleanFile();
}

public void OnAllPluginsLoaded()
{
	if (LibraryExists("gokz-global"))
	{
		gB_GOKZGlobal = true;
	}
	if (LibraryExists("gokz-localranks"))
	{
		gB_GOKZLocal = true;
	}
	if (LibraryExists("more-stats"))
	{
		gB_MoreStats = true;
	}
}

public void OnLibraryAdded(const char[] name)
{
	if (StrEqual(name, "gokz-global"))
	{
		gB_GOKZGlobal = true;
	}
	if (StrEqual(name, "gokz-localranks"))
	{
		gB_GOKZLocal = true;
	}
	if (StrEqual(name, "more-stats"))
	{
		gB_MoreStats = true;
	}
}

public void OnLibraryRemoved(const char[] name)
{
	if (StrEqual(name, "gokz-global"))
	{
		gB_GOKZGlobal = false;
	}
	if (StrEqual(name, "gokz-localranks"))
	{
		gB_GOKZLocal = false;
	}
	if (StrEqual(name, "more-stats"))
	{
		gB_MoreStats = false;
	}
}

public Action DiscordInit(int client, int argc)
{
	if (client == 0)
	{
		ReplyToCommand(client, "[GOKZ-Discord] This command can only be used in game.");
		return Plugin_Handled;
	}
	Record record;
	record.Init(client, 1, 133333.37, 0);
	record.MatchLocal(GetSteamAccountID(client), 1, GOKZ_GetCoreOption(client, Option_Mode), 133333.37, 0, false, 5.0, 2, 2, false, -5.0, 2, 2);
	// Rank 1 passes any min_record_type.
	record.MatchGlobal(client, 1, GOKZ_GetCoreOption(client, Option_Mode), TimeType_Pro, 1, 1, 133333.37);
	if (gB_MoreStats)
	{
		record.InitMoreStats(1,2,3,4,5,6,7,8,9,{1,2,3,4,5});
	}
	gA_Records.PushArray(record, sizeof(Record));
	ReplyToCommand(client, "[GOKZ-Discord] A fake record will be announced within 5 seconds.");
	return Plugin_Handled;
}

void InitAnnounceTimer()
{
	CreateTimer(5.0, Timer_CheckRecord, INVALID_HANDLE, TIMER_REPEAT);
}

public Action Timer_CheckRecord(Handle timer)
{
	Record record;
	int i = 0;
	while (i < gA_Records.Length)
	{
		gA_Records.GetArray(i, record, sizeof(Record));
		if (IsWaitingForRanks(record))
		{
			i++;
			continue;
		}
		gA_Records.Erase(i);
		DiscordAnnounceRecord(record);
	}
	return Plugin_Continue;
}

static bool IsWaitingForRanks(Record record)
{
	int age = GetTime() - record.timestamp;
	return (!record.matchedLocal && gB_GOKZLocal && gCV_UseLocalRank.BoolValue && age <= LOCAL_MAX_WAIT_TIME)
		|| (!record.matchedGlobal && gB_GOKZGlobal && gCV_UseGlobalRank.BoolValue && age <= GLOBAL_MAX_WAIT_TIME);
}

void DiscordAnnounceRecord(Record record)
{
	int recordType = record.GetRecordType(gCV_MinRankLocal.IntValue, gCV_MinRankGlobal.IntValue);
	if (recordType == RecordType_Default || recordType < gCV_MinRecordType.IntValue)
	{
		return;
	}
	if (!UpdateDiscordKV())
	{
		return;
	}
	char webHookURL[2048];
	GetWebHook(recordType, webHookURL, sizeof(webHookURL));
	JSON_Object payload = new JSON_Object();
	JSON_Array embeds = new JSON_Array();
	embeds.PushObject(CreateEmbed(record, recordType));
	payload.SetObject("embeds", embeds);
	SetText(payload, "content", AnnounceContent(record));
	JSON_Array mentionTypes = new JSON_Array();
	mentionTypes.PushString("roles");
	JSON_Object allowedMentions = new JSON_Object();
	allowedMentions.SetObject("parse", mentionTypes);
	payload.SetObject("allowed_mentions", allowedMentions);
	SendWebHook(webHookURL, payload);
	json_cleanup_and_delete(payload);
}

static char[] AnnounceContent(Record record)
{
	char value[MAX_FIELD_VALUE_LENGTH];
	gKV_DiscordConfig.Rewind();
	if (!gKV_DiscordConfig.JumpToKey("Content"))
	{
		return value;
	}

	gKV_DiscordConfig.GetString("Content", value, sizeof(value));
	DiscordReplaceString(record, value, sizeof(value));
	return value;
}
