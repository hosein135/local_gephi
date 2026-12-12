package gephiic;

import java.awt.AWTEvent;
import java.awt.Component;
import java.awt.Container;
import java.awt.Dialog;
import java.awt.IllegalComponentStateException;
import java.awt.Toolkit;
import java.awt.Window;
import java.awt.event.WindowEvent;
import java.lang.instrument.Instrumentation;
import java.util.Collections;
import java.util.IdentityHashMap;
import java.util.Set;
import javax.swing.JButton;
import javax.swing.SwingUtilities;

/**
 * Hides Gephi's startup dialogs and accepts the import confirmation.
 * pkgs.gephi 0.10.1 always opens that confirmation when a GEXF file is passed
 * on the command line, and it has no switch to skip it.
 */
public final class QuietDialogs {
    private static final Set<Window> HANDLED =
        Collections.newSetFromMap(new IdentityHashMap<Window, Boolean>());

    private QuietDialogs() {}

    public static void premain(String arguments, Instrumentation instrumentation) {
        Toolkit.getDefaultToolkit().addAWTEventListener(
            QuietDialogs::onEvent, AWTEvent.WINDOW_EVENT_MASK);
    }

    private static void onEvent(AWTEvent event) {
        if (event.getID() != WindowEvent.WINDOW_OPENED) {
            return;
        }
        if (!(event.getSource() instanceof Window)) {
            return;
        }
        Window window = (Window) event.getSource();
        if (!HANDLED.add(window)) {
            return;
        }
        String title = titleOf(window);
        if (title == null) {
            return;
        }
        if ("Welcome".equals(title) || "Welcome to Gephi".equals(title)) {
            window.setVisible(false);
            return;
        }
        if ("Import report".equals(title)) {
            parkOffScreen(window);
            SwingUtilities.invokeLater(() -> press(window, "OK"));
            return;
        }
        if ("New release of Gephi available".equals(title)) {
            parkOffScreen(window);
            SwingUtilities.invokeLater(() -> press(window, "Cancel"));
        }
    }

    private static String titleOf(Window window) {
        if (window instanceof Dialog) {
            return ((Dialog) window).getTitle();
        }
        return null;
    }

    private static void parkOffScreen(Window window) {
        window.setLocation(-4000, -4000);
        try {
            window.setOpacity(0f);
        } catch (IllegalComponentStateException ignored) {
            // Some window managers reject opacity. The dialog is still off-screen.
        }
    }

    private static void press(Window window, String label) {
        JButton button = findButton(window, label);
        if (button != null) {
            button.doClick();
            return;
        }
        window.setOpacity(1f);
        window.setLocationRelativeTo(null);
        window.toFront();
    }

    private static JButton findButton(Component component, String label) {
        if (component instanceof JButton) {
            JButton button = (JButton) component;
            String text = button.getText();
            if (text != null && label.equalsIgnoreCase(text.trim())) {
                return button;
            }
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
