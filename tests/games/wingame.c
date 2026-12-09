/*
 * wingame.c: a stand-in for a Windows game run through Wine, for scripts/test-games.
 *
 * It opens one window the way games do and writes what the game would see to a log file,
 * one event per line, so the test can tell whether Wine treats the window as the foreground
 * window and whether keys reach it:
 *   monitor X,Y WxH [primary]   each monitor Wine reports, at start
 *   window X,Y WxH              the window's rectangle once shown
 *   foreground 0|1              GetForegroundWindow() is (not) this window, on change
 *   activateapp 0|1, focus 0|1  the activation messages
 *   keydown VK, char CODE       keyboard messages (text boxes rely on these)
 *   rawkey VK                   raw input, which games read for movement; Windows (and Wine)
 *                               only deliver it to the foreground window
 *   held VK                     GetAsyncKeyState sees the key down (polled every 50 ms)
 *
 * Modes, after what games do:
 *   fullscreen  a borderless popup the size of the primary monitor, shown at once
 *   windowed    a normal window with a title bar
 *   splash      a small normal window first, then the fullscreen one, then the small one goes
 *               (games with a splash or loading window open two windows in a row)
 *   switch      a normal window that turns into the fullscreen popup after a moment, as
 *               DXGI's fullscreen switch does
 *
 * Usage: wingame.exe fullscreen|windowed|splash|switch LOGFILE SECONDS
 * Built with winegcc by scripts/test-games, as a Windows program, so it runs through Wine's
 * (or Proton's) X11 driver as a real game does. It closes itself after SECONDS.
 */
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <windows.h>

enum { TIMER_POLL = 1, TIMER_QUIT, TIMER_NEXT };
static const UINT next_step_ms = 1500;

static FILE *log_file;
static HINSTANCE instance;
static HWND game_window, splash_window;
static const char *mode;

static void next_step(HWND window);
static int last_foreground = -1;
static const UINT watched_keys[] = {'W', 'A', 'S', 'D', VK_ESCAPE};
static BOOL held[sizeof(watched_keys) / sizeof(watched_keys[0])];

static void say(const char *format, ...)
{
	va_list args;
	va_start(args, format);
	vfprintf(log_file, format, args);
	va_end(args);
	fputc('\n', log_file);
	fflush(log_file);
}

static BOOL CALLBACK report_monitor(HMONITOR monitor, HDC dc, LPRECT rect, LPARAM data)
{
	MONITORINFO info = {.cbSize = sizeof(info)};
	(void)dc;
	(void)data;
	GetMonitorInfoA(monitor, &info);
	say("monitor %ld,%ld %ldx%ld%s", rect->left, rect->top, rect->right - rect->left,
	    rect->bottom - rect->top, (info.dwFlags & MONITORINFOF_PRIMARY) ? " primary" : "");
	return TRUE;
}

static void poll_state(HWND window)
{
	const int foreground = GetForegroundWindow() == window;
	if (foreground != last_foreground) {
		say("foreground %d", foreground);
		last_foreground = foreground;
	}
	for (size_t i = 0; i < sizeof(watched_keys) / sizeof(watched_keys[0]); i++) {
		const BOOL down = (GetAsyncKeyState(watched_keys[i]) & 0x8000) != 0;
		if (down && !held[i])
			say("held %u", watched_keys[i]);
		held[i] = down;
	}
}

static LRESULT CALLBACK window_proc(HWND window, UINT message, WPARAM wparam, LPARAM lparam)
{
	switch (message) {
	case WM_ACTIVATEAPP:
		say("activateapp %d", wparam ? 1 : 0);
		break;
	case WM_SETFOCUS:
		say("focus 1");
		break;
	case WM_KILLFOCUS:
		say("focus 0");
		break;
	case WM_KEYDOWN:
		if (!(lparam & (1L << 30)))
			say("keydown %u", (unsigned)wparam);
		break;
	case WM_CHAR:
		say("char %u", (unsigned)wparam);
		break;
	case WM_INPUT: {
		RAWINPUT input;
		UINT size = sizeof(input);
		if (GetRawInputData((HRAWINPUT)lparam, RID_INPUT, &input, &size, sizeof(RAWINPUTHEADER)) !=
			    (UINT)-1 &&
		    input.header.dwType == RIM_TYPEKEYBOARD && !(input.data.keyboard.Flags & RI_KEY_BREAK))
			say("rawkey %u", input.data.keyboard.VKey);
		break;
	}
	case WM_TIMER:
		if (wparam == TIMER_POLL)
			poll_state(window);
		else if (wparam == TIMER_NEXT)
			next_step(window);
		else {
			say("closed");
			PostQuitMessage(0);
		}
		return 0;
	case WM_PAINT: {
		PAINTSTRUCT paint;
		HDC dc = BeginPaint(window, &paint);
		FillRect(dc, &paint.rcPaint, (HBRUSH)GetStockObject(BLACK_BRUSH));
		EndPaint(window, &paint);
		return 0;
	}
	}
	return DefWindowProcA(window, message, wparam, lparam);
}

static void report_window(HWND window)
{
	RECT rect;
	GetWindowRect(window, &rect);
	say("window %ld,%ld %ldx%ld", rect.left, rect.top, rect.right - rect.left, rect.bottom - rect.top);
}

static HWND open_window(BOOL fullscreen, int width, int height)
{
	/* Games in fullscreen open a borderless popup the size of the primary monitor; Wine then
	 * decides on its own whether to ask the window manager for fullscreen. */
	HWND window = fullscreen ? CreateWindowExA(0, "KiriTestGame", "Kiri test game", WS_POPUP, 0, 0,
	                                           GetSystemMetrics(SM_CXSCREEN),
	                                           GetSystemMetrics(SM_CYSCREEN), NULL, NULL, instance, NULL)
	                         : CreateWindowExA(0, "KiriTestGame", "Kiri test game", WS_OVERLAPPEDWINDOW,
	                                           CW_USEDEFAULT, CW_USEDEFAULT, width, height, NULL, NULL,
	                                           instance, NULL);
	if (!window) {
		say("error CreateWindow %lu", GetLastError());
		exit(1);
	}
	return window;
}

static void start_game_window(HWND window)
{
	game_window = window;
	/* No RIDEV_INPUTSINK: like most games, raw input arrives only while in the foreground. */
	const RAWINPUTDEVICE keyboard = {.usUsagePage = 1, .usUsage = 6, .dwFlags = 0, .hwndTarget = window};
	if (!RegisterRawInputDevices(&keyboard, 1, sizeof(keyboard)))
		say("error RegisterRawInputDevices %lu", GetLastError());
	ShowWindow(window, SW_SHOW);
	UpdateWindow(window);
	report_window(window);
	SetTimer(window, TIMER_POLL, 50, NULL);
}

static void next_step(HWND window)
{
	KillTimer(window, TIMER_NEXT);
	if (strcmp(mode, "splash") == 0) {
		start_game_window(open_window(TRUE, 0, 0));
		DestroyWindow(splash_window);
		say("splash closed");
	} else {
		/* What DXGI's SetFullscreenState does to the window (and DXVK copies). */
		SetWindowLongA(window, GWL_STYLE, WS_POPUP | WS_VISIBLE);
		SetWindowPos(window, HWND_TOP, 0, 0, GetSystemMetrics(SM_CXSCREEN), GetSystemMetrics(SM_CYSCREEN),
		             SWP_FRAMECHANGED | SWP_SHOWWINDOW);
		report_window(window);
	}
}

int main(int argc, char **argv)
{
	static const char *const modes[] = {"fullscreen", "windowed", "splash", "switch"};
	BOOL known = FALSE;
	for (size_t i = 0; argc == 4 && i < sizeof(modes) / sizeof(modes[0]); i++)
		known = known || strcmp(argv[1], modes[i]) == 0;
	if (!known) {
		fprintf(stderr, "usage: wingame fullscreen|windowed|splash|switch LOGFILE SECONDS\n");
		return 2;
	}
	mode = argv[1];
	/* Binary mode: plain \n line ends, as the test reads them. */
	log_file = fopen(argv[2], "wb");
	if (!log_file) {
		perror(argv[2]);
		return 1;
	}
	EnumDisplayMonitors(NULL, NULL, report_monitor, 0);

	instance = GetModuleHandleA(NULL);
	const WNDCLASSA window_class = {.lpfnWndProc = window_proc,
	                                .hInstance = instance,
	                                .hCursor = LoadCursorA(NULL, (LPCSTR)IDC_ARROW),
	                                .lpszClassName = "KiriTestGame"};
	RegisterClassA(&window_class);

	HWND timer_window;
	if (strcmp(mode, "splash") == 0) {
		splash_window = open_window(FALSE, 400, 300);
		ShowWindow(splash_window, SW_SHOW);
		say("splash shown");
		/* The steps run on a window that lives as long as the program. */
		timer_window = CreateWindowExA(0, "KiriTestGame", "", 0, 0, 0, 0, 0, HWND_MESSAGE, NULL, instance, NULL);
	} else {
		start_game_window(open_window(strcmp(mode, "fullscreen") == 0, 640, 480));
		timer_window = game_window;
	}
	if (strcmp(mode, "splash") == 0 || strcmp(mode, "switch") == 0)
		SetTimer(timer_window, TIMER_NEXT, next_step_ms, NULL);
	SetTimer(timer_window, TIMER_QUIT, (UINT)atoi(argv[3]) * 1000, NULL);

	MSG message;
	while (GetMessageA(&message, NULL, 0, 0) > 0) {
		TranslateMessage(&message);
		DispatchMessageA(&message);
	}
	fclose(log_file);
	return 0;
}
