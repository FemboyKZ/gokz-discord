void UpdateDiscordKV()
{
	gKV_DiscordConfig = new KeyValues("Discord");

	char sFile[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, sFile, sizeof(sFile), "configs/gokz-discord.cfg");

	if (!FileExists(sFile))
	{
		SetFailState("[GOKZ-Discord] \"%s\" not found!", sFile);
	}
	gKV_DiscordConfig.ImportFromFile(sFile);
}

void GetWebHook(Record record, char[] url, int size)
{
	UpdateDiscordKV();
	gKV_DiscordConfig.Rewind();
	if (!gKV_DiscordConfig.JumpToKey("Webhook"))
	{
		SetFailState("[GOKZ-Discord] Failed to obtain Discord webhook!");
	}

	int recordType = record.GetRecordType(gCV_MinRankLocal.IntValue, gCV_MinRankGlobal.IntValue);
	gKV_DiscordConfig.GetString(gC_RecordType_Names[recordType], url, size);
	// Use default if there's no override
	if (!url[0])
	{
		gKV_DiscordConfig.GetString("Default", url, size);
	}
}

void DiscordReplaceString(Record record, char[] input, int size)
{
	char buffer[128];
	// Map name
	ReplaceString(input, size, "MAP_NAME", record.mapName);

	// Course
	IntToString(record.course, buffer, sizeof(buffer));
	ReplaceString(input, size, "COURSE_NUMBER", buffer);

	// Player data
	ReplaceString(input, size, "PLAYER_NAME", record.playerName);

	ReplaceString(input, size, "PLAYER_STEAM2", record.steamID32);
	ReplaceString(input, size, "PLAYER_STEAM3", record.fullAccountID);
	ReplaceString(input, size, "PLAYER_FULLACCOUNTID", record.fullAccountID);
	IntToString(record.accountID, buffer, sizeof(buffer));
	ReplaceString(input, size, "PLAYER_ACCOUNTID", buffer);
	ReplaceString(input, size, "PLAYER_STEAM64", record.steamID64);

	// Host
	GetConVarString(FindConVar("hostname"), buffer, sizeof(buffer));
	ReplaceString(input, size, "HOST_NAME", buffer);
	int ip[4];
	SteamWorks_GetPublicIP(ip);
	FormatEx(buffer, sizeof(buffer), "%d.%d.%d.%d", ip[0], ip[1], ip[2], ip[3]);
	ReplaceString(input, size, "HOST_IP", buffer);
	IntToString(FindConVar("hostport").IntValue, buffer, sizeof(buffer));
	ReplaceString(input, size, "HOST_PORT", buffer);

	// Mode
	gKV_DiscordConfig.Rewind();
	if (!gKV_DiscordConfig.JumpToKey("Modes"))
	{
		SetFailState("[GOKZ-Discord] Failed to obtain Discord Modes config!");
	}
	gKV_DiscordConfig.GetString(gC_ModeNames[record.mode], buffer, sizeof(buffer));
	ReplaceString(input, size, "MODE_NAME", buffer);
}

void SendWebHook(const char[] url, JSON_Object payload)
{
	static char body[16384];
	json_encode(payload, body, sizeof(body));

	Handle request = SteamWorks_CreateHTTPRequest(k_EHTTPMethodPOST, url);
	if (request == null)
	{
		LogError("[GOKZ-Discord] Invalid webhook URL \"%s\"", url);
		return;
	}
	SteamWorks_SetHTTPRequestRawPostBody(request, "application/json; charset=UTF-8", body, strlen(body));
	SteamWorks_SetHTTPCallbacks(request, OnWebHookCompleted);
	SteamWorks_SendHTTPRequest(request);
}

static void OnWebHookCompleted(Handle request, bool failure, bool requestSuccessful, EHTTPStatusCode status)
{
	if (failure || !requestSuccessful || status < k_EHTTPStatusCode200OK || status >= k_EHTTPStatusCode300MultipleChoices)
	{
		int size;
		SteamWorks_GetHTTPResponseBodySize(request, size);
		char[] response = new char[size + 1];
		SteamWorks_GetHTTPResponseBodyData(request, response, size);
		LogError("[GOKZ-Discord] Webhook request failed (HTTP %d): %s", status, response);
	}
	delete request;
}
