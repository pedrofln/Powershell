*---------------------------------------------  netmessenger script README ---------------------------------------------*
* Author: Pedro Lima (pedrofln.blogspot.com)                                                                        *
* Version: 1.0 (PowerShell Edition)                                                                                 *
* Release Date: 01/09/2026                                                                                          *
* Objective: Explain the use of the netmessenger-eng.ps1 script                                                     *
*-----------------------------------------------------------------------------------------------------------------------*
* For original instructions and history, please visit my blog:
* http://pedrofln.blogspot.com/
*

*** INTRODUCTION:

It is well known to Windows administrators that the classic "NET SEND" command has been absent for a long time. 
While modern communication tools exist, there is still a frequent need for a simple, immediate way to broadcast 
alerts or messages to network computers without deploying complex software.

This new version calculates the evolution of the original VBScript tool into a modern PowerShell script. 
It utilizes the native MSG.EXE command found in Windows to deliver messages but wraps it in a robust PowerShell 
environment. Unlike the previous version which used pop-up windows, this version runs entirely in the 
console, featuring a progress bar and better error handling.

*** HOW TO RUN:

Right-click the "netmessenger-eng.ps1" file and select "Run with PowerShell". 
Note: For best results when querying Active Directory, it is recommended to run the script as an Administrator 
or with a user account that has administrative privileges on the target machines.

*** THE FIRST PROMPT "Type the message...":

Instead of a pop-up box, the script will ask you in the console window to type the message. 
Type your text and press ENTER.


*** THE SECOND PROMPT "Choose the target scope":

You are given three options to define who receives the message:

1) Type * for all computers
   If you choose this option, the script will automatically query Active Directory for all computer objects.
   
   * IMPROVEMENT IN POWERSHELL VERSION: This version uses .NET accelerators to query AD, so you do NOT need the RSAT 
     (Remote Server Administration Tools) module installed. It also automatically filters out disabled 
     computers to speed up the process.

   PREREQUISITES FOR DOMAIN USE:
   To ensure messages are delivered successfully, the target computers must allow Remote RPC. This is best 
   configured via Group Policy (GPO).

   -- Configuring via GPO --
   Open Group Policy Management, edit your Workstation Policy, and navigate to:
   Computer Configuration > Preferences > Windows Settings > Registry.
   
   Create a new Registry Item (Action: Replace):
   - Hive: HKEY_LOCAL_MACHINE
   - Key Path: SYSTEM\CurrentControlSet\Control\Terminal Server
   - Value Name: AllowRemoteRPC
   - Value Type: REG_DWORD
   - Value Data: 1
   - Base: Hexadecimal

   You also need to be sure that all domain workstations have the correct ports openned to listen to the messages when sent. 
   In the same GPO, go to the following:
   Computer Configuration > Policies > Security Settings > Windows Defender with Advanced Security > Windows Defender with Advanced Security > Inbound Rules.
   Right-click "Inbound Rules" and click "New Rule". In the first screen click "Custom" and click "Next". Confirm that "All programs" is selected and click "Next"
   In "Protocol Type" select "TCP" and in "Local Ports" choose "Specific Ports" and type "143, 443" (without the double quotes). Click "Next". In the next screen
   click "Next". In the "Action" screen make sure the "Allow the connection" is selected and click "Next". In the next, see if "Domain", "Private" and "Public"  
   are all selected and click "Next". Finally it will ask for the rule name. You can put "Windows Messenger" and Finish the rule clicking "Finish".
   PS: Ensure that any firewall between networks does not block those ports so that it can work with networks with different segments.

   -- Configuring via Script (No Domain) --
   If you do not have a domain or want to configure a standalone machine, use the included "enablemsg-eng.ps1" script and remember to configure the firewall
   rule above manually.
   
   IMPORTANT: The "enablemsg-eng.ps1" script MUST be run as Administrator. Right-click the file 
   and choose "Run with PowerShell". If UAC prompts you, accept it. This will set the necessary registry key automatically.

2) The single computer name
   Simply type the hostname of the target machine (e.g., DESKTOP-01 or localhost) and press ENTER.

3) A path to a file containing a list of computers
   Type the full path to a text file (e.g., C:\scripts\list.txt).
   The file must contain one computer name per line.
   
   Example of list.txt content:
   COMPUTER01
   COMPUTER02
   SERVER05

   The script will read the file and send the message to each machine sequentially, showing a progress bar 
   in the console window.

*** FINAL WORDS:

This tool was originally created to solve a specific need for simple network broadcasting. This PowerShell 
update ensures the tool remains useful for modern Windows environments (Windows 10, 11, Server 2016/2019/2022).

It is a workaround using the MSG command, but it works effectively for administrative alerts. If you liked it 
and want to improve the code, feel free to do so. Please remember to maintain the credits at the top of the script.

FECI QUOD POTUI, FACIANT MELIORA POTENTES!

Pedro Lima