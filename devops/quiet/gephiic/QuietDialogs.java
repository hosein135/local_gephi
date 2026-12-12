package gephiic;

import java.awt.AWTEvent;
import java.awt.Component;
import java.awt.Container;
import java.awt.Dialog;
import java.awt.Toolkit;
import java.awt.Window;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.lang.instrument.Instrumentation;
import java.util.Collections;
import java.util.IdentityHashMap;
import java.util.Set;
import javax.swing.JButton;
import javax.swing.JDialog;
import javax.swing.JRootPane;
import javax.swing.SwingUtilities;
import javax.swing.Timer;
import javax.swing.WindowConstants;

/**
 * Closes Gephi's startup dialogs.
 *
 * On Linux, JDialog.setVisible(false) often leaves the window on screen, which
 * is why the welcome close button does nothing. dispose() removes it.
 * The import confirmation has to be accepted or the graph never loads.
 */
public final class QuietDialogs {
    private static final Set<Window> ARMED =
        Collections.newSetFromMap(new IdentityHashMap<Window, Boolean>());
    private static final Set<Window> CLOSED =
        Collections.newSetFromMap(new IdentityHashMap<Window, Boolean>());
    private static final Set<Window> CLICKED =
        Collections.newSetFromMap(new IdentityHashMap<Window, Boolean>());

    private QuietDialogs() {}

    public static void premain(String arguments, Instrumentation instrumentation) {
        Toolkit.getDefaultToolkit().addAWTEventListener(QuietDialogs::onEvent, AWTEvent.WINDOW_EVENT_MASK);
        SwingUtilities.invokeLater(QuietDialogs::startSweep);
    }

    private static void startSweep() {
        Timer timer = new Timer(30, event -> sweep());
        timer.setRepeats(true);
        timer.start();
        Timer stop = new Timer(15000, event -> timer.stop());
        stop.setRepeats(false);
        stop.start();
    }

    private static void onEvent(AWTEvent event) {
        if (!(event instanceof WindowEvent)) {
            return;
        }
        WindowEvent windowEvent = (WindowEvent) event;
        int id = windowEvent.getID();
        if (id != WindowEvent.WINDOW_OPENED && id != WindowEvent.WINDOW_ACTIVATED
            && id != WindowEvent.WINDOW_CLOSING) {
            return;
        }
        act(windowEvent.getWindow(), id == WindowEvent.WINDOW_CLOSING);
    }

    private static void sweep() {
        for (Window window : Window.getWindows()) {
            if (window.isDisplayable()) {
                act(window, false);
            }
        }
    }

    private static void act(Window window, boolean closing) {
        String title = titleOf(window);
        if (title == null) {
            return;
        }
        if (isWelcome(title)) {
            armClose(window);
            closeNow(window);
            return;
        }
        if ("Import report".equals(title)) {
            if (closing) {
                closeNow(window);
                return;
            }
            SwingUtilities.invokeLater(() -> click(window, "OK"));
            return;
        }
        if (title.startsWith("New release of Gephi")) {
            armClose(window);
            SwingUtilities.invokeLater(() -> {
                if (!click(window, "Cancel")) {
                    closeNow(window);
                }
            });
        }
    }

    private static boolean isWelcome(String title) {
        return "Welcome".equals(title) || "Welcome to Gephi".equals(title);
    }

    private static String titleOf(Window window) {
        if (window instanceof Dialog) {
            return ((Dialog) window).getTitle();
        }
        return null;
    }

    /** Title-bar close must destroy the window. Hiding it leaves the frame up. */
    private static void armClose(Window window) {
        if (!ARMED.add(window)) {
            return;
        }
        if (window instanceof JDialog) {
            ((JDialog) window).setDefaultCloseOperation(WindowConstants.DISPOSE_ON_CLOSE);
        }
        window.addWindowListener(new WindowAdapter() {
            @Override
            public void windowClosing(WindowEvent event) {
                closeNow(window);
            }
        });
    }

    private static void closeNow(Window window) {
        if (!CLOSED.add(window)) {
            return;
        }
        SwingUtilities.invokeLater(() -> {
            if (window.isDisplayable()) {
                window.dispose();
            }
            // setVisible(false) during open leaves the frame up on Linux.
            // If dispose ran too early, try again on the next sweep.
            if (window.isDisplayable()) {
                CLOSED.remove(window);
            }
        });
    }

    private static boolean click(Window window, String label) {
        if (!window.isDisplayable()) {
            return true;
        }
        if (CLICKED.contains(window)) {
            return true;
        }
        JButton button = null;
        JRootPane root = SwingUtilities.getRootPane(window);
        if (root != null) {
            JButton fallback = root.getDefaultButton();
            if (fallback != null && label.equalsIgnoreCase(textOf(fallback))) {
                button = fallback;
            }
        }
        if (button == null) {
            button = findButton(window, label);
        }
        if (button == null) {
            return false;
        }
        CLICKED.add(window);
        button.doClick();
        return true;
    }

    private static String textOf(JButton button) {
        String text = button.getText();
        return text == null ? "" : text.trim();
    }

    private static JButton findButton(Component component, String label) {
        if (component instanceof JButton && label.equalsIgnoreCase(textOf((JButton) component))) {
            return (JButton) component;
        }
        if (component instanceof Container) {
            for (Component child : ((Container) component).getComponents()) {
                JButton found = findButton(child, label);
                if (found != null) {
                    return found;
                }
            }
        }
        return null;
    }
}
