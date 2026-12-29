# GOKZ - Discord Module

![Downloads](https://img.shields.io/github/downloads/FemboyKZ/gokz-discord/total?style=flat-square) ![Last commit](https://img.shields.io/github/last-commit/FemboyKZ/gokz-discord?style=flat-square) ![Open issues](https://img.shields.io/github/issues/FemboyKZ/gokz-discord?style=flat-square) ![Closed issues](https://img.shields.io/github/issues-closed/FemboyKZ/gokz-discord?style=flat-square) ![Size](https://img.shields.io/github/repo-size/FemboyKZ/gokz-discord?style=flat-square) ![GitHub Workflow Status](https://img.shields.io/github/actions/workflow/status/FemboyKZ/gokz-discord/master.yml?style=flat-square)

An optional module for GOKZ that posts server records to a Discord channel using webhooks.

[**Examples**](https://i.imgur.com/CbTlTfd.png).

## Installation

1. Make sure your server is up to date.
2. Install GOKZ and all the dependencies if you didn't do it yet.
3. Download the latest version from the ``Release`` tab and extract it to ``csgo``.
4. Get your webhook URL from your Discord server and replace ``insert webhook here`` with yours in ``csgo/addons/sourcemod/configs/gokz-discord.cfg``.
5. Restart the server or type `sm plugins load gokz-discord` in the console to load the plugin.
6. The config file will be automatically generated in `cfg/sourcemod/gokz/gokz-discord.cfg`

### Create a Webhook URL

As a server administrator, go on ``Server Settings``  then ``Integrations`` then ``Webhooks``. Click on ``New Webhook``, choose the name of your webhook and its channel, then click on ``Copy Webhook URL`` to obtain the link.

Changing the webhook's name or channel will **not** alter the link.

### Requirements

* Sourcemod and Metamod
* [GOKZ](https://github.com/kzglobalteam/gokz), with global and/or localranks modules
* [SteamWorks](https://github.com/alliedmodders/SM-SteamWorks)
* [More Stats](https://github.com/FemboyKZ/more-stats) (Optional)

If your GOKZ server is global, it already has all the required dependencies. Note that your server does **not** need to be global in order to use this plugin.

## Configuration

* Webhook configs can be found in `addons/sourcemod/configs/gokz-discord.cfg`.
* You can modify the phrases in `addons/sourcemod/translations/gokz-discord.phrases.txt`.
* Once the plugin has been loaded, you can modify the cvars in `cfg/sourcemod/gokz/gokz-discord.cfg`.
* Type `sm_testdiscord` in game to post a fake record to your webhook. This needs root admin access.
