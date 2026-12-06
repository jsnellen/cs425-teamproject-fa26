package edu.jsu.mcis.cs425.teamproject;

import com.github.cliftonlabs.json_simple.JsonArray;
import com.github.cliftonlabs.json_simple.JsonObject;
import com.github.cliftonlabs.json_simple.Jsonable;

import edu.jsu.mcis.cs425.tas_fa26.Employee;
import edu.jsu.mcis.cs425.tas_fa26.EventType;
import edu.jsu.mcis.cs425.tas_fa26.Punch;
import edu.jsu.mcis.cs425.tas_fa26.Shift;
import edu.jsu.mcis.cs425.tas_fa26.dao.DAOFactory;
import edu.jsu.mcis.cs425.tas_fa26.dao.DAOUtility;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.sql.Connection;
import java.time.Duration;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.time.temporal.TemporalAdjusters;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;


@WebServlet(name = "PunchEditorServlet", urlPatterns = {"/main/PunchEditorServlet"})
public class PunchEditorServlet extends HttpServlet {

    private static final DateTimeFormatter DATE_FORMAT =
            DateTimeFormatter.ofPattern("EEE MM/dd/yyyy", Locale.ENGLISH);

    private static final DateTimeFormatter TIME_FORMAT =
            DateTimeFormatter.ofPattern("hh:mm:ss a", Locale.ENGLISH);


    // ---------------------------------------------------------
    // GET requests: load employees or retrieve punch history
    // ---------------------------------------------------------

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        if (!isAdministrative(request)) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN);
            return;
        }

        String action = request.getParameter("action");
        Jsonable result;

        try {
            DAOFactory daoFactory = getDAOFactory(request);

            if ("employees".equals(action)) {
                result = listEmployees(daoFactory);
            }
            else if ("history".equals(action)) {
                result = getPunchHistory(request, daoFactory);
            }
            else {
                result = error("Unknown Punch Editor action.");
            }
        }
        catch (Exception e) {
            e.printStackTrace();
            result = error("The requested Punch Editor information could not be loaded.");
        }

        writeJson(response, result);
    }


    // ---------------------------------------------------------
    // POST requests: create or delete punches
    // ---------------------------------------------------------

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        if (!isAdministrative(request)) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN);
            return;
        }

        Jsonable result;

        try {
            DAOFactory daoFactory = getDAOFactory(request);
            String action = request.getParameter("action");

            if ("create".equals(action)) {
                result = createPunch(request, daoFactory);
            }
            else if ("delete".equals(action)) {
                result = deletePunch(request, daoFactory);
            }
            else {
                result = error("Unknown Punch Editor action.");
            }
        }
        catch (IllegalArgumentException e) {
            result = error(e.getMessage());
        }
        catch (Exception e) {
            e.printStackTrace();
            result = error("The requested punch change could not be completed.");
        }

        writeJson(response, result);
    }


    // ---------------------------------------------------------
    // Employee list
    // ---------------------------------------------------------

    private Jsonable listEmployees(DAOFactory daoFactory) throws Exception {

        JsonArray employees = new JsonArray();

        // A null department ID requests employees from all departments.
        ArrayList<Employee> records = daoFactory.getEmployeeDAO().list(null);

        for (Employee employee : records) {

            // Punches are associated with employee badges.
            // Employees without badges cannot have punches entered here.
            if (employee.getBadge() == null) {
                continue;
            }

            JsonObject item = new JsonObject();

            item.put("id", employee.getId());

            item.put("name",
                    employee.getLastname() + ", " + employee.getFirstname());

            item.put("department",
                    employee.getDepartment() == null
                            ? "Unassigned"
                            : employee.getDepartment().getDescription());

            item.put("badge", employee.getBadge().getId());

            employees.add(item);
        }

        // Sort alphabetically by last name.
        employees.sort((a, b) -> {
            String nameA = (String) ((JsonObject) a).get("name");
            String nameB = (String) ((JsonObject) b).get("name");

            return nameA.compareToIgnoreCase(nameB);
        });

        return employees;
    }


    // ---------------------------------------------------------
    // Punch history for one employee and one pay period
    // ---------------------------------------------------------

    private Jsonable getPunchHistory(
            HttpServletRequest request,
            DAOFactory daoFactory) throws Exception {

        Employee employee = findEmployee(request, daoFactory);

        LocalDate[] period = getPayPeriod(request.getParameter("weekDate"));

        LocalDate start = period[0];
        LocalDate end = period[1];

        // Retrieve punches using the supplied PunchDAO.
        ArrayList<Punch> punches = daoFactory.getPunchDAO().list(
                employee.getBadge(), start, end);

        // Ensure chronological order.
        punches.sort(Comparator.comparing(Punch::getOriginaltimestamp));


        // Apply the official TAS adjustment rules.
        // Cache shifts by date so that we do not repeatedly look them up.
        Map<LocalDate, Shift> shiftsByDate = new HashMap<>();

        for (Punch punch : punches) {

            LocalDate punchDate =
                    punch.getOriginaltimestamp().toLocalDate();

            Shift shift;

            if (shiftsByDate.containsKey(punchDate)) {
                shift = shiftsByDate.get(punchDate);
            }
            else {
                shift = daoFactory.getShiftDAO().find(
                        employee.getBadge(), punchDate);

                shiftsByDate.put(punchDate, shift);
            }

            if (shift != null) {
                punch.adjust(shift);
            }
        }


        // Store the accrued time against the corresponding Clock Out punch.
        
        Map<Integer, String> accruedByPunch = new HashMap<>();
        long totalMinutes = 0;

        Punch pendingClockIn = null;

        for (Punch punch : punches) {
            EventType type = punch.getPunchtype();

            if (type == EventType.CLOCK_IN) {
                if (pendingClockIn == null) {
                    pendingClockIn = punch;
                }
            }
            else if (type == EventType.CLOCK_OUT) {
                if (pendingClockIn != null) {
                    LocalDateTime clockInTime = adjustedOrOriginal(pendingClockIn);
                    LocalDateTime clockOutTime = adjustedOrOriginal(punch);

                    if (clockOutTime.isAfter(clockInTime)) {
                        ArrayList<Punch> pair = new ArrayList<>();
                        pair.add(pendingClockIn);
                        pair.add(punch);

                        LocalDate clockInDate =
                            pendingClockIn.getOriginaltimestamp().toLocalDate();

                        Shift pairShift = shiftsByDate.get(clockInDate);

                        long minutes;

                        if (pairShift != null) {
                            minutes = DAOUtility.calculateTotalMinutes(pair, pairShift);
                        }
                        else {
                            minutes = Duration.between(clockInTime, clockOutTime).toMinutes();
                        }

                        if (minutes > 0) {
                            accruedByPunch.put(punch.getId(), formatHours(minutes));
                            totalMinutes += minutes;
                        }
                    }
                }

                pendingClockIn = null;
            }
            else if (type == EventType.TIME_OUT) {
                // TIME OUT is a placeholder, not an actual Clock Out.
                // Discard the incomplete pair.
                pendingClockIn = null;
            }
        }



        // Convert the punches into JSON objects for the JSP.
        JsonArray rows = new JsonArray();

        for (Punch punch : punches) {

            LocalDateTime original =
                    punch.getOriginaltimestamp();

            LocalDateTime adjusted =
                    adjustedOrOriginal(punch);

            JsonObject row = new JsonObject();

            row.put("id", punch.getId());

            row.put("terminalId",
                    punch.getTerminalid() == 0
                            ? "0 (Manual Entry)"
                            : String.valueOf(punch.getTerminalid()));

            row.put("type", punch.getPunchtype().toString());

            row.put("date", original.format(DATE_FORMAT));

            row.put("originalTime", original.format(TIME_FORMAT));

            row.put("adjustedTime", adjusted.format(TIME_FORMAT));

            row.put("adjustment",
                    punch.getAdjustmenttype() == null
                            ? "None"
                            : punch.getAdjustmenttype().toString());

            row.put("hours",
                    accruedByPunch.getOrDefault(punch.getId(), ""));

            rows.add(row);
        }


        JsonObject result = new JsonObject();

        result.put("employee",
                employee.getLastname() + ", " + employee.getFirstname());

        result.put("badge", employee.getBadge().getId());

        result.put("periodStart", start.toString());

        result.put("periodEnd", end.toString());

        result.put("periodLabel",
                start.format(DateTimeFormatter.ofPattern("MM/dd/yyyy"))
                + " - "
                + end.format(DateTimeFormatter.ofPattern("MM/dd/yyyy")));

        result.put("totalHours", formatHours(totalMinutes));

        result.put("punches", rows);

        return result;
    }


    // ---------------------------------------------------------
    // Create a manual Clock In or Clock Out punch
    // ---------------------------------------------------------

    private Jsonable createPunch(
            HttpServletRequest request,
            DAOFactory daoFactory) throws Exception {

        Employee employee = findEmployee(request, daoFactory);

        LocalDate[] period =
                getPayPeriod(request.getParameter("weekDate"));

        LocalDate date;
        LocalTime time;
        EventType type;

        try {
            date = LocalDate.parse(required(request, "date"));
            time = LocalTime.parse(required(request, "time"));
            type = EventType.valueOf(required(request, "type"));
        }
        catch (Exception e) {
            throw new IllegalArgumentException(
                    "Enter a valid date, time, and punch type.");
        }


        // A manual punch must belong to the selected pay period.
        if (date.isBefore(period[0]) || date.isAfter(period[1])) {
            throw new IllegalArgumentException(
                    "The new punch date must fall within the selected pay period.");
        }


        // Only Clock In and Clock Out may be entered manually.
        if (type != EventType.CLOCK_IN && type != EventType.CLOCK_OUT) {
            throw new IllegalArgumentException(
                    "Only Clock In and Clock Out punches can be entered manually.");
        }


        /*
         * The five-argument Punch constructor lets us provide the
         * manually-entered timestamp.
         *
         * PunchDAO.create() inserts the terminal ID, badge ID,
         * original timestamp, and event type. It does not insert
         * the Punch object's ID.
         *
         * Terminal ID 0 represents Manual Entry.
         */
        Punch punch = new Punch(
                0,
                0,
                employee.getBadge(),
                LocalDateTime.of(date, time),
                type
        );

        Integer newId = daoFactory.getPunchDAO().create(punch);

        if (newId == null) {
            return error("The new punch could not be saved.");
        }

        JsonObject result = new JsonObject();

        result.put("success", true);

        result.put("message",
                "The manual punch was added successfully.");

        result.put("id", newId);

        return result;
    }


    // ---------------------------------------------------------
    // Delete an existing punch
    // ---------------------------------------------------------

    private Jsonable deletePunch(
            HttpServletRequest request,
            DAOFactory daoFactory) throws Exception {

        Employee employee = findEmployee(request, daoFactory);

        LocalDate[] period =
                getPayPeriod(request.getParameter("weekDate"));

        int punchId;

        try {
            punchId = Integer.parseInt(required(request, "punchId"));
        }
        catch (Exception e) {
            throw new IllegalArgumentException(
                    "Select a punch to delete.");
        }


        // Retrieve the punch before deleting it.
        Punch punch = daoFactory.getPunchDAO().find(punchId);

        if (punch == null
                || punch.getBadge() == null
                || !punch.getBadge().getId().equals(
                        employee.getBadge().getId())) {

            throw new IllegalArgumentException(
                    "That punch does not belong to the selected employee.");
        }


        // Also verify that the punch falls within the selected pay period.
        LocalDate punchDate =
                punch.getOriginaltimestamp().toLocalDate();

        if (punchDate.isBefore(period[0])
                || punchDate.isAfter(period[1])) {

            throw new IllegalArgumentException(
                    "That punch is outside the selected pay period.");
        }


        boolean deleted =
                daoFactory.getPunchDAO().delete(punchId);

        if (!deleted) {
            return error("The selected punch could not be deleted.");
        }

        JsonObject result = new JsonObject();

        result.put("success", true);

        result.put("message",
                "The selected punch was deleted successfully.");

        return result;
    }


    // ---------------------------------------------------------
    // Helper methods
    // ---------------------------------------------------------

    private Employee findEmployee(
            HttpServletRequest request,
            DAOFactory daoFactory) throws Exception {

        String id = required(request, "employeeId");

        int employeeId;

        try {
            employeeId = Integer.parseInt(id);
        }
        catch (NumberFormatException e) {
            throw new IllegalArgumentException(
                    "Please select an employee.");
        }

        Employee employee =
                daoFactory.getEmployeeDAO().find(employeeId);

        if (employee == null || employee.getBadge() == null) {
            throw new IllegalArgumentException(
                    "The selected employee could not be found or has no badge.");
        }

        return employee;
    }


    private LocalDate[] getPayPeriod(String dateValue) {

        if (dateValue == null || dateValue.trim().isEmpty()) {
            throw new IllegalArgumentException(
                    "Please select a pay period date.");
        }

        LocalDate date;

        try {
            date = LocalDate.parse(dateValue);
        }
        catch (Exception e) {
            throw new IllegalArgumentException(
                    "Please enter a valid pay period date.");
        }

        // Pay periods run Sunday through Saturday.
        LocalDate start =
                date.with(TemporalAdjusters.previousOrSame(DayOfWeek.SUNDAY));

        LocalDate end = start.plusDays(6);

        return new LocalDate[] {start, end};
    }


    private LocalDateTime adjustedOrOriginal(Punch punch) {

        return punch.getAdjustedtimestamp() == null
                ? punch.getOriginaltimestamp()
                : punch.getAdjustedtimestamp();
    }


    private String formatHours(long minutes) {

        long hours = minutes / 60;
        long remainder = minutes % 60;

        return String.format("%02d:%02d", hours, remainder);
    }


    private String required(HttpServletRequest request, String name) {

        String value = request.getParameter(name);

        if (value == null || value.trim().isEmpty()) {
            throw new IllegalArgumentException(
                    "Missing required field: " + name + ".");
        }

        return value.trim();
    }


    private DAOFactory getDAOFactory(HttpServletRequest request) {

        HttpSession session = request.getSession();

        DAOFactory daoFactory =
                (DAOFactory) session.getAttribute("daoFactory");

        if (daoFactory == null) {

            Connection connection = AppUtilities.getConnection();

            if (connection == null) {
                throw new IllegalStateException(
                        "A database connection could not be obtained.");
            }

            daoFactory = new DAOFactory(connection);

            session.setAttribute("daoFactory", daoFactory);
        }

        return daoFactory;
    }


    private boolean isAdministrative(HttpServletRequest request) {

        return request.isUserInRole("admin")
                || request.isUserInRole("secretary");
    }


    private JsonObject error(String message) {

        JsonObject result = new JsonObject();

        result.put("error", message);
        result.put("success", false);

        return result;
    }


    private void writeJson(
            HttpServletResponse response,
            Jsonable result) throws IOException {

        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        response.setHeader("Cache-Control", "no-store");

        response.getWriter().println(result.toJson());
    }

}
