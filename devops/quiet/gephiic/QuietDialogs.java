package gephiic;

import java.awt.AWTEvent;
import java.awt.Component;
import java.awt.Container;
import java.awt.Dialog;
import java.awt.Font;
import java.awt.Toolkit;
import java.awt.Window;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.lang.instrument.Instrumentation;
import java.lang.reflect.Method;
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
        Timer labels = new Timer(700, event -> showNodeLabels());
        labels.setRepeats(true);
        labels.start();
        Timer stop = new Timer(45000, event -> {
            timer.stop();
            labels.stop();
        });
        stop.setRepeats(false);
        stop.start();
    }

    /**
     * Overview leaves node labels off (VizConfig.defaultShowNodeLabels is false).
     * The workspace view is created after the file loads, so this keeps applying
     * until that view exists. Gephi 0.10.1 reads the text from the node label
     * when no text column is selected, which is the GEXF label ("500 NAND").
     */
    private static void showNodeLabels() {
        try {
            Class<?> modulesClass = Class.forName("org.openide.modules.Modules");
            Object modules = modulesClass.getMethod("getDefault").invoke(null);
            Object module = findModule(modules, modulesClass, new String[] {
                "org.gephi.graph.api", "org.gephi.graph-api"
            });
            if (module == null) {
                return;
            }
            ClassLoader cl = (ClassLoader) module.getClass().getMethod("getClassLoader").invoke(module);
            Class<?> lookupClass = Class.forName("org.openide.util.Lookup", true, cl);
            Object lookup = lookupClass.getMethod("getDefault").invoke(null);
            Method lookupOne = lookupClass.getMethod("lookup", Class.class);

            Class<?> projectClass = Class.forName("org.gephi.project.api.ProjectController", true, cl);
            Object project = lookupOne.invoke(lookup, projectClass);
            if (project == null) {
                return;
            }
            Object workspace = projectClass.getMethod("getCurrentWorkspace").invoke(project);
            if (workspace == null) {
                return;
            }
            Class<?> graphClass = Class.forName("org.gephi.graph.api.GraphController", true, cl);
            Object graphController = lookupOne.invoke(lookup, graphClass);
            Object graphModel = null;
            for (Method method : graphClass.getMethods()) {
                if ("getGraphModel".equals(method.getName()) && method.getParameterCount() == 1) {
                    graphModel = method.invoke(graphController, workspace);
                    break;
                }
            }
            if (graphModel == null) {
                return;
            }
            Object graph = graphModel.getClass().getMethod("getGraph").invoke(graphModel);
            int nodes = (Integer) graph.getClass().getMethod("getNodeCount").invoke(graph);
            if (nodes <= 0) {
                return;
            }
            enableOverviewLabels(modules, modulesClass);
        } catch (Throwable ignored) {
            // Gephi is still starting. The next tick tries again.
        }
    }

    private static void enableOverviewLabels(Object modules, Class<?> modulesClass) throws Exception {
        Object vizModule = findModule(modules, modulesClass, new String[] {
            "org.gephi.visualization.impl",
            "org.gephi.visualizationimpl",
            "org.gephi.visualization"
        });
        if (vizModule == null) {
            vizModule = moduleWithClass(modules, modulesClass, "org.gephi.visualization.VizController");
        }
        if (vizModule == null) {
            return;
        }
        ClassLoader cl = (ClassLoader) vizModule.getClass().getMethod("getClassLoader").invoke(vizModule);
        Class<?> vizClass = Class.forName("org.gephi.visualization.VizController", true, cl);
        Object viz = vizClass.getMethod("getInstance").invoke(null);
        try {
            vizClass.getMethod("refreshWorkspace").invoke(viz);
        } catch (NoSuchMethodException ignored) {
            // Older builds only expose the current model.
        }
        Object vizModel = vizClass.getMethod("getVizModel").invoke(viz);
        try {
            if (Boolean.TRUE.equals(vizModel.getClass().getMethod("isDefaultModel").invoke(vizModel))) {
                return;
            }
        } catch (NoSuchMethodException ignored) {
            // The model that is current is the one on screen.
        }
        Object textModel = vizModel.getClass().getMethod("getTextModel").invoke(vizModel);
        // No columns: the renderer uses each node's own label, the GEXF text.
        for (Method method : textModel.getClass().getMethods()) {
            if ("setTextColumns".equals(method.getName()) && method.getParameterCount() == 2) {
                Class<?> columnType = method.getParameterTypes()[0].getComponentType();
                Object none = java.lang.reflect.Array.newInstance(columnType, 0);
                method.invoke(textModel, none, none);
                break;
            }
        }
        textModel.getClass().getMethod("setNodeFont", Font.class)
            .invoke(textModel, new Font("Arial", Font.BOLD, 32));
        textModel.getClass().getMethod("setShowNodeLabels", boolean.class).invoke(textModel, Boolean.TRUE);
        try {
            Object textManager = vizClass.getMethod("getTextManager").invoke(viz);
            textManager.getClass().getMethod("setModel", textModel.getClass()).invoke(textManager, textModel);
        } catch (NoSuchMethodException ignored) {
            // The text model listener already points at this workspace.
        }
    }

    private static Object findModule(Object modules, Class<?> modulesClass, String[] codeNames) throws Exception {
        Method findModule = modulesClass.getMethod("findCodeNameBase", String.class);
        for (String codeName : codeNames) {
            Object module = findModule.invoke(modules, codeName);
            if (module != null) {
                return module;
            }
        }
        return null;
    }

    private static Object moduleWithClass(Object modules, Class<?> modulesClass, String className) throws Exception {
        for (Method method : modulesClass.getMethods()) {
            if (method.getParameterCount() != 0) {
                continue;
            }
            if (!"all".equals(method.getName()) && !"getModules".equals(method.getName())) {
                continue;
            }
            Object collection = method.invoke(modules);
            if (!(collection instanceof Iterable)) {
                continue;
            }
            for (Object module : (Iterable<?>) collection) {
                Object loader = module.getClass().getMethod("getClassLoader").invoke(module);
                if (!(loader instanceof ClassLoader)) {
                    continue;
                }
                try {
                    Class.forName(className, false, (ClassLoader) loader);
                    return module;
                } catch (ClassNotFoundException ignored) {
                    // This module does not contain the visualization controller.
                }
            }
        }
        return null;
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
