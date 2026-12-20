package io.github.pakompom.spacerangershd;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.webkit.MimeTypeMap;
import android.os.ParcelFileDescriptor;
import java.io.File;
import java.io.FileNotFoundException;
import java.io.IOException;

/** Read-only access to the imported help tree for the selected HTML reader. */
public final class GameHelpProvider extends ContentProvider {
    private File helpRoot() throws FileNotFoundException {
        File root = new File(new File(requireContext().getFilesDir(), "game"), "help");
        try {
            String canonical = root.getCanonicalPath();
            if (!canonical.startsWith(new File(requireContext().getFilesDir(), "game")
                    .getCanonicalPath() + File.separator))
                throw new FileNotFoundException("Invalid help directory");
        } catch (IOException error) {
            throw new FileNotFoundException(error.toString());
        }
        return root;
    }

    private File resolve(Uri uri) throws FileNotFoundException {
        File root = helpRoot();
        String relative = uri.getPath();
        if (relative == null || !relative.startsWith("/help/"))
            throw new FileNotFoundException("Invalid help path");
        File target;
        try {
            target = new File(new File(requireContext().getFilesDir(), "game"),
                              relative.substring(1)).getCanonicalFile();
            String base = root.getCanonicalPath() + File.separator;
            if (!target.getPath().startsWith(base) || !target.isFile())
                throw new FileNotFoundException("Help resource not found");
        } catch (IOException error) {
            throw new FileNotFoundException(error.toString());
        }
        return target;
    }

    @Override public boolean onCreate() { return true; }

    @Override
    public String getType(Uri uri) {
        String name = uri.getLastPathSegment();
        String extension = name == null || !name.contains(".") ? ""
                : name.substring(name.lastIndexOf('.') + 1).toLowerCase(java.util.Locale.ROOT);
        String type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension);
        return type == null ? "application/octet-stream" : type;
    }

    @Override
    public ParcelFileDescriptor openFile(Uri uri, String mode) throws FileNotFoundException {
        if (!"r".equals(mode))
            throw new FileNotFoundException("Help files are read-only");
        return ParcelFileDescriptor.open(resolve(uri), ParcelFileDescriptor.MODE_READ_ONLY);
    }

    @Override
    public Cursor query(Uri uri, String[] projection, String selection,
                        String[] selectionArgs, String sortOrder) {
        try {
            File file = resolve(uri);
            String[] columns = projection == null
                    ? new String[] {"_display_name", "_size"} : projection;
            MatrixCursor cursor = new MatrixCursor(columns, 1);
            Object[] row = new Object[columns.length];
            for (int i = 0; i < columns.length; i++) {
                if ("_display_name".equals(columns[i]))
                    row[i] = file.getName();
                else if ("_size".equals(columns[i]))
                    row[i] = file.length();
            }
            cursor.addRow(row);
            return cursor;
        } catch (FileNotFoundException error) {
            return null;
        }
    }

    @Override public Uri insert(Uri uri, ContentValues values) {
        throw new UnsupportedOperationException("Read-only provider");
    }
    @Override public int delete(Uri uri, String selection, String[] selectionArgs) {
        throw new UnsupportedOperationException("Read-only provider");
    }
    @Override public int update(Uri uri, ContentValues values, String selection,
                                String[] selectionArgs) {
        throw new UnsupportedOperationException("Read-only provider");
    }
}
