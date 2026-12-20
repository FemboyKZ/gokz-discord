SPCOMP ?= spcomp64
SCRIPTING := addons/sourcemod/scripting
# Order matters, first match wins:
# json + SteamWorks > GlobalAPI > gokz > more-stats
INCLUDES := $(SCRIPTING)/include \
	submodules/sm-json/$(SCRIPTING)/include \
	submodules/SM-SteamWorks/Pawn/includes \
	submodules/csgo-sm-globalapi/include \
	submodules/gokz/$(SCRIPTING)/include \
	submodules/discord-api/include \
	submodules/DateTime \
	submodules/more-stats/$(SCRIPTING)/include

$(SCRIPTING)/gokz-discord.smx: FORCE
	$(SPCOMP) $(SCRIPTING)/gokz-discord.sp $(addprefix -i,$(INCLUDES)) -o$@

FORCE:
