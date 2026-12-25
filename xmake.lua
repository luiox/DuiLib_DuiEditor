-- Standalone project, or includes(".../xmake.lua") from a host such as mlaunch.
local standalone = os.projectdir() == os.scriptdir()
if standalone then
    set_project("DuiLib_DuiEditor")
    set_version("1.1.0")
    set_xmakever("2.8.3")
    add_rules("mode.debug", "mode.release")
    add_rules("plugin.compile_commands.autoupdate", {outputdir = "."})
end

-- Use xmake's built-in -k/--kind, not a second option named kind.
local kind = get_config("kind") or "static"
local xml = standalone and "pugixml" or "duilib_pugixml"

option("no_imageboxex")
    set_default(false)
    set_showmenu(true)
    set_description("Omit the ATL-based ImageBoxEx control")
option_end()
option("no_activex")
    set_default(false)
    set_showmenu(true)
    set_description("Omit the ATL-based Flash and WebBrowser controls")
option_end()

-- This fork uses ui_pugi, not the system pugixml ABI. Keep the standalone
-- library name for luiox-repo, but do not take over a host's pugixml target.
local function build_mode()
    if is_mode("debug") then
        set_symbols("debug")
        set_optimize("none")
    elseif is_mode("release") then
        set_optimize("faster")
    end
end

target(xml)
    set_kind("static")
    set_languages("cxx17")
    build_mode()
    add_files("3rd/pugixml/pugixml.cpp")
    add_defines("PUGIXML_WCHAR_MODE")
target_end()

target("DuiLib")
    set_kind(kind)
    set_languages("cxx17")
    build_mode()
    add_deps(xml)
    add_includedirs("DuiLib", {public = true})
    add_headerfiles("DuiLib/(**.h)", "DuiLib/(**.tlh)", "DuiLib/(**.hpp)")
    remove_headerfiles("DuiLib/StdAfx.h")
    -- Source exclusions: 3rd/README.md. NanoSVG/STB live in IRender.cpp only.
    add_files("DuiLib/*.cpp", "DuiLib/Control/*.cpp", "DuiLib/Core/*.cpp",
              "DuiLib/Layout/*.cpp", "DuiLib/Render/*.cpp", "DuiLib/Utils/*.cpp")
    remove_files("DuiLib/Utils/unzip.cpp", "DuiLib/Utils/UIDataExchange.cpp")
    remove_files("DuiLib/**/*Sdl.cpp", "DuiLib/**/*SDL.cpp")
    add_defines("WIN32", "WINDOWS", "UNICODE", "_UNICODE", {public = true})
    if kind == "static" then
        add_defines("UILIB_STATIC", {public = true})
    else
        add_defines("UILIB_EXPORTS")
    end
    add_syslinks("user32", "gdi32", "gdiplus", "comctl32", "ole32", "oleaut32",
                 "imm32", "winmm", "version", "uxtheme", "advapi32", "shell32",
                 {public = kind == "static"})
    if has_config("no_imageboxex") then
        add_defines("DUILIB_NO_IMAGEBOXEX", {public = true})
        remove_files("DuiLib/Control/UIImageBoxEx.cpp")
    end
    if has_config("no_activex") then
        add_defines("DUILIB_NO_ACTIVEX", {public = true})
        remove_files("DuiLib/Control/UIFlash.cpp", "DuiLib/Control/UIWebBrowser.cpp")
    end
    on_load(function (target)
        assert(target:is_static() or target:is_shared(), "DuiLib requires -k static or -k shared")
    end)
target_end()

if standalone then
    includes("tests", "Demos/HiDPITest")
end
