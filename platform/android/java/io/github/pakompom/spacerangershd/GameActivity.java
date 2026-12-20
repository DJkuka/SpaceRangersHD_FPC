package io.github.pakompom.spacerangershd;

import android.content.Context;
import android.content.ContentValues;
import android.content.ComponentName;
import android.content.Intent;
import android.content.ActivityNotFoundException;
import android.net.Uri;
import android.content.res.Configuration;
import android.os.Bundle;
import android.os.Build;
import android.os.Environment;
import android.os.StrictMode;
import android.provider.MediaStore;
import android.database.Cursor;
import android.webkit.MimeTypeMap;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewConfiguration;
import android.view.WindowManager;
import android.widget.*;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.io.FileInputStream;
import java.io.BufferedOutputStream;
import java.util.HashSet;
import java.util.Locale;
import org.libsdl.app.SDLActivity;
import org.libsdl.app.SDLSurface;

/** SDL owns rendering, audio, external input, and background lifecycle. */
public final class GameActivity extends SDLActivity {
    static native void nativeCancelTouch();
    private static native void nativeInputMode(int flags);
    private static native void nativeScroll(int direction);
    private static native void nativeToggleKeyboard();
    private static native void nativeDensityChanged(int densityDpi);
    static native void nativeArcadeInput(int controls, int axes, int buttons);
    private final HashSet<Integer> heldKeys = new HashSet<>();
    private boolean right, hover, toolsHidden, toolsExpanded;
    private LinearLayout panel, tools;
    private Context textContext;
    private GameFiles files;
    private int densityDpi;
    private ArcadeControls arcadeControls;

    // Called on SDL's game thread; Android views belong to the UI thread.
    public void setArcadeControls(int controls) {
        runOnUiThread(() -> {
            if (arcadeControls != null)
                arcadeControls.setControls(controls);
        });
    }

    // CHM Reader X's manifest accepts file:// only. Stage the complete help
    // tree in the public Downloads collection so its MANAGE_EXTERNAL_STORAGE
    // permission can read the index and all relative assets.
    private String publicHelpRelativeRoot() {
        return Environment.DIRECTORY_DOWNLOADS + "/SpaceRangersHD-GameHelp/" +
               getPackageName() + "/";
    }

    private String helpMimeType(File file) {
        String extension = MimeTypeMap.getFileExtensionFromUrl(file.getName());
        if ("htm".equalsIgnoreCase(extension) || "html".equalsIgnoreCase(extension))
            return "text/html";
        if ("css".equalsIgnoreCase(extension))
            return "text/css";
        String mime = MimeTypeMap.getSingleton().getMimeTypeFromExtension(
            extension == null ? "" : extension.toLowerCase(Locale.ROOT));
        return mime == null ? "application/octet-stream" : mime;
    }

    private File publishHelpFile(File source, String relativeDirectory) throws IOException {
        android.content.ContentResolver resolver = getContentResolver();
        Uri collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI;
        ContentValues values = new ContentValues();
        values.put(MediaStore.MediaColumns.DISPLAY_NAME, source.getName());
        values.put(MediaStore.MediaColumns.MIME_TYPE, helpMimeType(source));
        values.put(MediaStore.MediaColumns.RELATIVE_PATH,
                   publicHelpRelativeRoot() + relativeDirectory);
        values.put(MediaStore.MediaColumns.IS_PENDING, 1);

        Uri item = resolver.insert(collection, values);
        if (item == null)
            throw new IOException("MediaStore could not create " + source.getName());

        try {
            try (InputStream input = new FileInputStream(source);
                 OutputStream raw = resolver.openOutputStream(item, "w")) {
                if (raw == null)
                    throw new IOException("Cannot write " + source.getName());
                try (OutputStream output = new BufferedOutputStream(raw)) {
                    byte[] buffer = new byte[64 * 1024];
                    int count;
                    while ((count = input.read(buffer)) != -1)
                        output.write(buffer, 0, count);
                }
            }

            ContentValues ready = new ContentValues();
            ready.put(MediaStore.MediaColumns.IS_PENDING, 0);
            if (resolver.update(item, ready, null, null) != 1)
                throw new IOException("Cannot publish " + source.getName());

            String[] projection = {MediaStore.MediaColumns.DATA};
            String path = null;
            try (Cursor cursor = resolver.query(item, projection, null, null, null)) {
                if (cursor != null && cursor.moveToFirst() && !cursor.isNull(0))
                    path = cursor.getString(0);
            }
            if (path == null || path.isEmpty())
                throw new IOException("Android did not return the shared file path");
            File published = new File(path);
            if (!published.isFile())
                throw new IOException("Published help file is not accessible: " + path);
            return published;
        } catch (IOException | RuntimeException error) {
            resolver.delete(item, null, null);
            throw error;
        }
    }

    private void publishHelpDirectory(File directory, String relativeDirectory,
                                      File[] publishedIndex) throws IOException {
        File[] children = directory.listFiles();
        if (children == null)
            throw new IOException("Cannot read help directory: " + directory);
        java.util.Arrays.sort(children,
            (left, right) -> left.getName().compareToIgnoreCase(right.getName()));
        for (File child : children) {
            if (child.isDirectory()) {
                publishHelpDirectory(child, relativeDirectory + child.getName() + "/",
                                     publishedIndex);
            } else if (child.isFile()) {
                File published = publishHelpFile(child, relativeDirectory);
                if (relativeDirectory.isEmpty() &&
                    child.getName().equalsIgnoreCase("indexR.htm"))
                    publishedIndex[0] = published;
            } else {
                throw new IOException("Unsupported help entry: " + child);
            }
        }
    }

    private File prepareHelpForChmReader(File helpDirectory) throws IOException {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q)
            throw new IOException("Public MediaStore help export requires Android 10 or newer");

        File sourceIndex = new File(helpDirectory, "indexR.htm");
        if (!sourceIndex.isFile())
            throw new IOException("help/indexR.htm was not found");

        String relativeRoot = publicHelpRelativeRoot();
        // Remove only the dedicated directory created by this app, so removed
        // files from an older game import cannot remain beside the new index.
        getContentResolver().delete(MediaStore.Downloads.EXTERNAL_CONTENT_URI,
            MediaStore.MediaColumns.RELATIVE_PATH + " LIKE ?",
            new String[] {relativeRoot + "%"});

        File[] publishedIndex = new File[1];
        publishHelpDirectory(helpDirectory, "", publishedIndex);
        if (publishedIndex[0] == null || !publishedIndex[0].isFile())
            throw new IOException("Could not publish help/indexR.htm");
        return publishedIndex[0];
    }

    private void launchChmReader(File htmlFile) {
        final String readerPackage = "com.pdagate.chmreader";
        try {
            // These are the exact exported component and file:// HTML handler
            // declared in the reader manifest supplied by the user.
            getPackageManager().getPackageInfo(readerPackage, 0);
            Intent intent = new Intent(Intent.ACTION_VIEW);
            intent.setComponent(new ComponentName(
                readerPackage, "com.pdagate.chmreaderlib.CHMReader"));
            intent.addCategory(Intent.CATEGORY_DEFAULT);
            intent.setDataAndType(Uri.fromFile(htmlFile), "text/html");

            // The reader's legacy manifest requires file://. Restrict the
            // temporary StrictMode relaxation to this one explicit hand-off.
            StrictMode.VmPolicy previousPolicy = StrictMode.getVmPolicy();
            try {
                StrictMode.setVmPolicy(new StrictMode.VmPolicy.Builder().build());
                startActivity(intent);
            } finally {
                StrictMode.setVmPolicy(previousPolicy);
            }
        } catch (android.content.pm.PackageManager.NameNotFoundException |
                 ActivityNotFoundException error) {
            Toast.makeText(textContext, R.string.help_reader_missing,
                           Toast.LENGTH_LONG).show();
        } catch (SecurityException error) {
            Toast.makeText(textContext, R.string.help_open_failed,
                           Toast.LENGTH_LONG).show();
        }
    }

    // Called by the Pascal game thread through JNI.
    public void openGameHelp() {
        runOnUiThread(() -> {
            File helpDirectory = new File(new File(getFilesDir(), "game"), "help");
            if (!new File(helpDirectory, "indexR.htm").isFile()) {
                Toast.makeText(textContext, R.string.help_missing, Toast.LENGTH_LONG).show();
                return;
            }
            Toast.makeText(textContext, R.string.help_preparing, Toast.LENGTH_SHORT).show();
            new Thread(() -> {
                try {
                    File sharedIndex = prepareHelpForChmReader(helpDirectory);
                    runOnUiThread(() -> {
                        if (!isFinishing() && !isDestroyed())
                            launchChmReader(sharedIndex);
                    });
                } catch (Exception error) {
                    String detail = error.getMessage() == null
                        ? error.toString() : error.getMessage();
                    runOnUiThread(() -> {
                        if (!isFinishing() && !isDestroyed())
                            Toast.makeText(textContext,
                                textContext.getString(R.string.help_prepare_failed, detail),
                                Toast.LENGTH_LONG).show();
                    });
                }
            }, "publish-game-help").start();
        });
    }

    public void setToolsHidden(int hidden) {
        runOnUiThread(() -> {
            toolsHidden = hidden != 0;
            if (toolsHidden)
                releaseControls();
            if (tools != null)
                tools.setVisibility(toolsHidden ? View.GONE : View.VISIBLE);
        });
    }

    @Override
    public void loadLibraries() {
        // SDL calls this before JNI setup or starting the game thread. Only
        // nonblocking locking and at most two recovery renames happen here;
        // recursive cleanup belongs to the launcher's transfer worker.
        try {
            files = GameFiles.acquire(this);
            files.recover();
        } catch (IOException | SecurityException error) {
            closeFiles(files);
            files = null;
            String message;
            if (error instanceof GameFiles.Failure) {
                GameFiles.Failure failure = (GameFiles.Failure)error;
                message = failure.detail == null
                              ? textContext.getString(failure.resource)
                              : textContext.getString(failure.resource, failure.detail);
            } else {
                message =
                    textContext.getString(R.string.launcher_error_access_files, error.toString());
            }
            // SDL displays this reason and follows its normal safe teardown
            // path for a failed startup, without initializing native state.
            throw new IllegalStateException(message, error);
        }
        super.loadLibraries();
    }

    @Override
    protected void onCreate(Bundle state) {
        densityDpi = getResources().getDisplayMetrics().densityDpi;
        updateTextContext();
        super.onCreate(state);
        setTitle(textContext.getString(R.string.app_name));
        if (!mBrokenLibraries)
            createControls();
    }

    private void updateTextContext() {
        Configuration configuration = new Configuration(getResources().getConfiguration());
        configuration.setLocale(
            new Locale("english".equals(getIntent().getStringExtra("language")) ? "en" : "ru"));
        textContext = createConfigurationContext(configuration);
    }

    private static void closeFiles(GameFiles files) {
        if (files != null) {
            try {
                files.close();
            } catch (IOException ignored) {
                // Process exit also releases the OS lease.
            }
        }
    }

    @Override
    protected SDLSurface createSDLSurface(Context context) {
        return new SDLSurface(context) {
            @Override
            public boolean onTouch(View view, MotionEvent event) {
                // SDL2 converts cancellation to finger-up. Notify Pascal first,
                // then let SDL release its fingers without committing a tap.
                if (event.getActionMasked() == MotionEvent.ACTION_CANCEL)
                    nativeCancelTouch();
                return super.onTouch(view, event);
            }
        };
    }

    @Override
    protected String[] getLibraries() {
        return new String[] {"SDL2", "okgf", "main"};
    }

    @Override
    protected String[] getArguments() {
        File user = new File(getFilesDir(), "user");
        user.mkdirs();
        String language = getIntent().getStringExtra("language");
        return new String[] {
            "--game-dir",   new File(getFilesDir(), "game").toString(),
            "--user-dir",   user.toString(),
            "--language",   language == null ? "russian" : language,
            "--ui-density", Float.toString(getResources().getDisplayMetrics().density),
            "--touch-slop", Integer.toString(ViewConfiguration.get(this).getScaledTouchSlop())};
    }

    @Override
    public void onConfigurationChanged(Configuration configuration) {
        super.onConfigurationChanged(configuration);
        updateTextContext();
        int density = getResources().getDisplayMetrics().densityDpi;
        if (density != densityDpi) {
            densityDpi = density;
            if (!mBrokenLibraries)
                nativeDensityChanged(density);
        }
        // The native bitmap UI does not use Android font preferences. Recreate
        // only its Java tools so font/locale/theme changes preserve the session.
        if (tools != null && !mBrokenLibraries) {
            releaseControls();
            mLayout.removeView(tools);
            createTools();
            arcadeControls.refreshLayout();
        }
    }

    private void createControls() {
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        arcadeControls = new ArcadeControls(textContext, mLayout);
        createTools();
    }

    private void createTools() {
        tools = new LinearLayout(textContext);
        tools.setOrientation(LinearLayout.VERTICAL);
        tools.setVisibility(toolsHidden ? View.GONE : View.VISIBLE);
        RelativeLayout.LayoutParams position = new RelativeLayout.LayoutParams(-2, -2);
        position.addRule(RelativeLayout.ALIGN_PARENT_LEFT);
        position.addRule(RelativeLayout.ALIGN_PARENT_TOP);
        mLayout.addView(tools, position);
        // Keep the tap target inside the corner reserved by MobileControlsInset,
        // regardless of the translated title or Android's font size.
        int size = Math.round(48 * getResources().getDisplayMetrics().density);
        ImageButton toggle = new ImageButton(this);
        toggle.setImageResource(R.drawable.ic_controls);
        toggle.setContentDescription(textContext.getString(R.string.controls_title));
        toggle.setBackgroundColor(0x9918202a);
        tools.addView(toggle, size, size);
        panel = new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        panel.setBackgroundColor(0xee18202a);
        ScrollView scroll = new ScrollView(this);
        scroll.addView(panel);
        // Let the panel scroll within the space left below its toggle, including
        // after rotation or when the keyboard reduces the available height.
        tools.addView(scroll, new LinearLayout.LayoutParams(-2, -2, 1));
        scroll.setVisibility(toolsExpanded ? View.VISIBLE : View.GONE);
        toggle.setOnClickListener(v -> {
            nativeCancelTouch();
            toolsExpanded = !toolsExpanded;
            scroll.setVisibility(toolsExpanded ? View.VISIBLE : View.GONE);
        });
        LinearLayout row = row();
        Button mouse = button(row, R.string.controls_right_click);
        if (right)
            mouse.setText(textContext.getString(R.string.controls_right_click_on));
        mouse.setOnClickListener(v -> {
            right = !right;
            nativeInputMode((right ? 1 : 0) | (hover ? 2 : 0));
            mouse.setText(textContext.getString(right ? R.string.controls_right_click_on
                                                      : R.string.controls_right_click));
        });
        button(row, R.string.controls_keyboard).setOnClickListener(v -> nativeToggleKeyboard());
        row = row();
        Button inspect = button(row, R.string.controls_hover);
        if (hover)
            inspect.setText(textContext.getString(R.string.controls_hover_on));
        inspect.setOnClickListener(v -> {
            hover = !hover;
            nativeInputMode((right ? 1 : 0) | (hover ? 2 : 0));
            inspect.setText(textContext.getString(hover ? R.string.controls_hover_on
                                                        : R.string.controls_hover));
        });
        row = row();
        key(row, "Esc", KeyEvent.KEYCODE_ESCAPE);
        key(row, "Enter", KeyEvent.KEYCODE_ENTER);
        key(row, textContext.getString(R.string.controls_space), KeyEvent.KEYCODE_SPACE);
        row = row();
        key(row, textContext.getString(R.string.controls_save), KeyEvent.KEYCODE_F2);
        key(row, textContext.getString(R.string.controls_load), KeyEvent.KEYCODE_F3);
        row = row();
        button(row, R.string.controls_scroll_up).setOnClickListener(v -> nativeScroll(1));
        button(row, R.string.controls_scroll_down).setOnClickListener(v -> nativeScroll(-1));
        row = row();
        key(row, "←", KeyEvent.KEYCODE_DPAD_LEFT);
        key(row, "↑", KeyEvent.KEYCODE_DPAD_UP);
        key(row, "↓", KeyEvent.KEYCODE_DPAD_DOWN);
        key(row, "→", KeyEvent.KEYCODE_DPAD_RIGHT);
        row = row();
        key(row, "Z", KeyEvent.KEYCODE_Z);
        key(row, "X", KeyEvent.KEYCODE_X);
    }

    private LinearLayout row() {
        LinearLayout row = new LinearLayout(this);
        panel.addView(row);
        return row;
    }
    private Button button(LinearLayout row, String title) {
        Button button = new Button(this);
        button.setText(title);
        button.setTextSize(12);
        button.setMinWidth(0);
        button.setMinimumWidth(0);
        row.addView(button, new LinearLayout.LayoutParams(-2, -2));
        return button;
    }
    private Button button(LinearLayout row, int title) {
        return button(row, textContext.getString(title));
    }
    private void key(LinearLayout row, String title, int key) {
        button(row, title).setOnTouchListener((view, event) -> {
            int action = event.getActionMasked();
            if (action == MotionEvent.ACTION_DOWN) {
                heldKeys.add(key);
                onNativeKeyDown(key);
                view.setPressed(true);
            } else if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) {
                heldKeys.remove(key);
                onNativeKeyUp(key);
                view.setPressed(false);
            }
            return true;
        });
    }
    @Override
    public void onBackPressed() {
        // Navigation gestures can reach this callback without hardware key
        // events. SDL's trapped-back default would simply discard them.
        if (!mBrokenLibraries) {
            onNativeKeyDown(KeyEvent.KEYCODE_ESCAPE);
            onNativeKeyUp(KeyEvent.KEYCODE_ESCAPE);
            // Let Escape dismiss a pinned inspection before cancellation clears
            // it. The same press must not also leave the screen.
            nativeCancelTouch();
        } else {
            finish();
        }
    }

    private void releaseControls() {
        if (!mBrokenLibraries) {
            if (arcadeControls != null)
                arcadeControls.cancelInput();
            nativeCancelTouch();
            for (int key : heldKeys)
                onNativeKeyUp(key);
            heldKeys.clear();
        }
    }

    @Override
    protected void onPause() {
        releaseControls();
        super.onPause();
    }
    @Override
    protected void onDestroy() {
        super.onDestroy();
        closeFiles(files);
        // This activity has a private :game process. A relaunch needs fresh FPC
        // globals and runtime state; the launcher/import worker stays alive.
        android.os.Process.killProcess(android.os.Process.myPid());
    }
}
