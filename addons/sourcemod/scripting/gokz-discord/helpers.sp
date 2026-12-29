bool UpdateDiscordKV()
{
	char sFile[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, sFile, sizeof(sFile), "configs/gokz-discord.cfg");

	KeyValues kv = new KeyValues("Discord");
	// ImportFromFile returns true on a syntax error.
	if (!kv.ImportFromFile(sFile)
		|| !HasSection(kv, "Webhook")
		|| !HasSection(kv, "Map")
		|| !HasSection(kv, "EmbedColors")
		|| !HasSection(kv, "Modes")
		|| (gCV_ShowServer.BoolValue && !HasSection(kv, "Server"))
		|| (gCV_ShowThumbnail.BoolValue && !HasSection(kv, "Thumbnail")))
	{
		LogError("[GOKZ-Discord] Failed to load \"%s\", %s.", sFile, gKV_DiscordConfig == null ? "record not announced" : "using the previous config");
		delete kv;
		return gKV_DiscordConfig != null;
	}

	delete gKV_DiscordConfig;
	gKV_DiscordConfig = kv;
	return true;
}

static bool HasSection(KeyValues kv, const char[] name)
{
	kv.Rewind();
	if (!kv.JumpToKey(name))
	{
		LogError("[GOKZ-Discord] Config section \"%s\" is missing.", name);
		return false;
	}
	return true;
}

// output needs 3x the size of input.
void EscapeMarkdown(const char[] input, char[] output)
{
	int length;
	for (int i = 0; input[i] != '\0'; i++)
	{
		// An escaped bracket may still end a link.
		if (input[i] == '[' || input[i] == ']')
		{
			length += strcopy(output[length], 4, input[i] == '[' ? "\xEF\xBC\xBB" : "\xEF\xBC\xBD");
			continue;
		}
		if (FindCharInString("\\`*_~|<>@#:-", input[i]) != -1)
		{
			output[length++] = '\\';
		}
		output[length++] = input[i];
	}
	output[length] = '\0';
}

void GetWebHook(int recordType, char[] url, int size)
{
	gKV_DiscordConfig.Rewind();
	gKV_DiscordConfig.JumpToKey("Webhook");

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
	gKV_DiscordConfig.JumpToKey("Modes");
	gKV_DiscordConfig.GetString(gC_ModeNames[record.mode], buffer, sizeof(buffer));
	ReplaceString(input, size, "MODE_NAME", buffer);
}

// sm-json cuts code points above U+FFFF, so split them into surrogates.
void SetText(JSON_Object obj, const char[] key, const char[] text)
{
	int total = strlen(text);
	char[] buffer = new char[total * 3 / 2 + 1];
	int i, length, size;
	while (i < total)
	{
		int c = json_ascii_to_utf8(text[i], total - i, size);
		if (size != 4)
		{
			buffer[length++] = text[i++];
			continue;
		}
		c -= 0x10000;
		buffer[length++] = 0xED;
		buffer[length++] = 0xA0 | (c >> 16);
		buffer[length++] = 0x80 | ((c >> 10) & 0x3F);
		buffer[length++] = 0xED;
		buffer[length++] = 0xB0 | ((c >> 6) & 0x0F);
		buffer[length++] = 0x80 | (c & 0x3F);
		i += 4;
	}
	buffer[length] = '\0';
	obj.SetString(key, buffer);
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
	if (!SteamWorks_SendHTTPRequest(request))
	{
		LogError("[GOKZ-Discord] Failed to send the webhook request");
		delete request;
	}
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
