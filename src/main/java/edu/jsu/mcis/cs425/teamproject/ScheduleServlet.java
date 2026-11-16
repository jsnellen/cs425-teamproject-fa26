/**
 *
 * @author Dillon
 */

package edu.jsu.mcis.cs425.teamproject;

import com.github.cliftonlabs.json_simple.JsonArray;
import com.github.cliftonlabs.json_simple.JsonObject;
import com.github.cliftonlabs.json_simple.Jsonable;
import edu.jsu.mcis.cs425.tas_fa26.DailySchedule;
import edu.jsu.mcis.cs425.tas_fa26.Department;
import edu.jsu.mcis.cs425.tas_fa26.Employee;
import edu.jsu.mcis.cs425.tas_fa26.Shift;
import edu.jsu.mcis.cs425.tas_fa26.dao.DAOFactory;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.TextStyle;
import java.time.temporal.TemporalAdjusters;
import java.util.HashSet;
import java.util.Locale;
import java.util.Set;

@WebServlet(name = "ScheduleServlet", urlPatterns = {"/main/ScheduleServlet"})
public class ScheduleServlet extends HttpServlet {

    private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        String action = request.getParameter("action");

        // No action: this is the entry point from the menu. Hand the page what it shows.
        if (action == null) {
            boolean administrative = isAdministrative(request);
            request.setAttribute("administrative", administrative);
            request.setAttribute("username", request.getRemoteUser());
            request.setAttribute("roleLabel", getRoleLabel(request));
            request.setAttribute("accent", administrative ? "#4a5d4e" : "#3f5f5a");
            request.getRequestDispatcher("/main/schedulePlanner.jsp").forward(request, response);
            return;
        }

        // Otherwise the page's JavaScript is asking for data: answer with JSON
        Jsonable result;

        try {
            DAOFactory daoFactory = getDAOFactory(request);

            if (action.equals("employees")) {
                result = listEmployees(request, daoFactory);
            }
            else if (action.equals("week")) {
                result = getWeek(request, daoFactory);
            }
            else {
                result = error("Unknown action.");
            }
        }
        catch (Exception e) {
            e.printStackTrace();
            result = error("The schedule could not be loaded.");
        }

        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        response.getWriter().println(result.toJson());
    }

    // ---- Employees this user is allowed to see ----

    private Jsonable listEmployees(HttpServletRequest request, DAOFactory daoFactory) throws Exception {

        Set<Integer> allowed = isAdministrative(request) ? null : getAllowedDepartments(request);

        JsonArray list = new JsonArray();

        for (Department department : daoFactory.getDepartmentDAO().list()) {

            if (allowed != null && !allowed.contains(department.getId())) {
                continue;
            }

            for (Employee employee : daoFactory.getEmployeeDAO().list(department.getId())) {
                JsonObject item = new JsonObject();
                item.put("id", employee.getId());
                item.put("name", employee.getLastname() + ", " + employee.getFirstname());
                item.put("department", department.getDescription());
                list.add(item);
            }
        }

        // Alphabetical by name (last name first), not grouped by department
        list.sort((a, b) -> ((String) ((JsonObject) a).get("name"))
                .compareToIgnoreCase((String) ((JsonObject) b).get("name")));

        return list;
    }

    // ---- One employee's schedule for a Sunday-to-Saturday week ----

    private Jsonable getWeek(HttpServletRequest request, DAOFactory daoFactory) throws Exception {

        String idParam = request.getParameter("id");

        if (idParam == null || idParam.isEmpty()) {
            return error("Please choose an employee.");
        }

        Employee employee = daoFactory.getEmployeeDAO().find(Integer.parseInt(idParam));

        if (employee == null) {
            return error("That employee could not be found.");
        }

        // Server-side check: supervisors only see their own departments
        if (!isAdministrative(request)) {
            Set<Integer> allowed = getAllowedDepartments(request);
            if (employee.getDepartment() == null || !allowed.contains(employee.getDepartment().getId())) {
                return error("You do not have access to that employee.");
            }
        }

        LocalDate date = LocalDate.now();
        String dateParam = request.getParameter("date");
        if (dateParam != null && !dateParam.isEmpty()) {
            try {
                date = LocalDate.parse(dateParam);
            }
            catch (Exception e) {
                // bad date: keep today
            }
        }

        // Pay periods run Sunday through Saturday
        LocalDate weekStart = date.with(TemporalAdjusters.previousOrSame(DayOfWeek.SUNDAY));

        // The DAOs do the schedule work: one shift with this week's overrides, one without
        Shift effective = daoFactory.getShiftDAO().find(employee.getBadge(), weekStart.plusDays(1));
        Shift base = daoFactory.getShiftDAO().find(employee.getBadge());

        JsonArray days = new JsonArray();
        long totalMinutes = 0;

        for (int i = 0; i < 7; i++) {

            LocalDate day = weekStart.plusDays(i);
            DayOfWeek dow = day.getDayOfWeek();

            DailySchedule eff = dayOf(effective, dow);
            DailySchedule orig = dayOf(base, dow);

            long minutes = (eff == null) ? 0 : eff.getShiftduration() - eff.getLunchduration();
            totalMinutes += minutes;

            JsonObject item = new JsonObject();
            item.put("day", dow.getDisplayName(TextStyle.FULL, Locale.ENGLISH));
            item.put("date", day.toString());
            item.put("minutes", minutes);
            item.put("override", !same(eff, orig));

            if (eff != null) {
                item.put("shiftstart", eff.getShiftstart().format(TIME));
                item.put("shiftstop", eff.getShiftstop().format(TIME));
                item.put("lunchstart", eff.getLunchstart().format(TIME));
                item.put("lunchstop", eff.getLunchstop().format(TIME));
            }

            days.add(item);
        }

        JsonObject week = new JsonObject();
        week.put("employee", employee.getFirstname() + " " + employee.getLastname());
        week.put("weekstart", weekStart.toString());
        week.put("weekend", weekStart.plusDays(6).toString());
        week.put("totalminutes", totalMinutes);
        week.put("days", days);

        return week;
    }

    // ---- Small helpers ----

    private DAOFactory getDAOFactory(HttpServletRequest request) {

        HttpSession session = request.getSession();
        DAOFactory daoFactory = (DAOFactory) session.getAttribute("daoFactory");

        if (daoFactory == null) {
            daoFactory = new DAOFactory(AppUtilities.getConnection());
            session.setAttribute("daoFactory", daoFactory);
        }

        return daoFactory;
    }

    private boolean isAdministrative(HttpServletRequest request) {
        return request.isUserInRole("admin") || request.isUserInRole("secretary");
    }

    private String getRoleLabel(HttpServletRequest request) {
        if (request.isUserInRole("admin")) return "Administrator";
        if (request.isUserInRole("secretary")) return "Secretary";
        if (request.isUserInRole("supervisor")) return "Supervisor";
        return "User";
    }

    // No DAO covers the supervisor table, so this one lookup is done here
    private Set<Integer> getAllowedDepartments(HttpServletRequest request) throws Exception {

        Set<Integer> allowed = new HashSet<>();

        try (Connection conn = AppUtilities.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT departmentid FROM supervisor WHERE username = ?")) {

            ps.setString(1, request.getRemoteUser());

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    allowed.add(rs.getInt("departmentid"));
                }
            }
        }

        return allowed;
    }

    // A day's schedule from a shift; null if the shift has none for that day
    private DailySchedule dayOf(Shift shift, DayOfWeek day) {
        try {
            return (shift == null) ? null : shift.getDailySchedule(day);
        }
        catch (Exception e) {
            return null;
        }
    }

    // True if two daily schedules have the same shift and lunch times
    private boolean same(DailySchedule a, DailySchedule b) {
        if (a == null || b == null) {
            return a == b;
        }
        return a.getShiftstart().equals(b.getShiftstart())
            && a.getShiftstop().equals(b.getShiftstop())
            && a.getLunchstart().equals(b.getLunchstart())
            && a.getLunchstop().equals(b.getLunchstop());
    }

    private JsonObject error(String message) {
        JsonObject result = new JsonObject();
        result.put("error", message);
        return result;
    }

}

