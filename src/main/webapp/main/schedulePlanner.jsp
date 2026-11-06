<%-- 
    Document   : schedulePlanner
    Created on : Nov 6, 2026, 1:42:30 PM
    Author     : Dillon
--%>

<%@page import="java.sql.Connection"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="java.time.DayOfWeek"%>
<%@page import="java.time.Duration"%>
<%@page import="java.time.LocalDate"%>
<%@page import="java.time.LocalTime"%>
<%@page import="java.time.format.DateTimeFormatter"%>
<%@page import="java.time.format.TextStyle"%>
<%@page import="java.time.temporal.TemporalAdjusters"%>
<%@page import="java.util.ArrayList"%>
<%@page import="java.util.HashSet"%>
<%@page import="java.util.Locale"%>
<%@page import="edu.jsu.mcis.cs425.teamproject.AppUtilities"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.DailySchedule"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.Department"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.Employee"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.Shift"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.dao.DAOFactory"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>

<%!
    // ---- Helper methods ----

    // Formats a time like 07:00
    String fmt(LocalTime t) {
        return (t == null) ? "--" : t.format(DateTimeFormatter.ofPattern("HH:mm"));
    }

    // Scheduled minutes for one day (shift length minus lunch); handles overnight shifts
    long minutes(DailySchedule d) {
        if (d == null) 
            return 0;
        long shift = Duration.between(d.getShiftstart(), d.getShiftstop()).toMinutes();
        if (shift < 0) 
            shift += 24 * 60;
        long lunch = Duration.between(d.getLunchstart(), d.getLunchstop()).toMinutes();
        if (lunch < 0) 
            lunch += 24 * 60;
        return shift - lunch;
    }

    // True if two daily schedules have the same shift and lunch times
    boolean same(DailySchedule a, DailySchedule b) {
        if (a == null || b == null) 
            return a == b;
        return a.getShiftstart().equals(b.getShiftstart())
            && a.getShiftstop().equals(b.getShiftstop())
            && a.getLunchstart().equals(b.getLunchstart())
            && a.getLunchstop().equals(b.getLunchstop());
    }

    // Gets a day's schedule from a shift; null if the shift has none for that day
    DailySchedule dayOf(Shift s, DayOfWeek d) {
        try {
            return (s == null) ? null : s.getDailySchedule(d);
        } catch (Exception e) {
            return null;
        }
    }
%>
<%
    // Same DAOFactory-in-session logic as index.jsp
    DAOFactory daoFactory = (DAOFactory) session.getAttribute("daoFactory");
    if (daoFactory == null) {
        daoFactory = new DAOFactory(AppUtilities.getConnection());
        session.setAttribute("daoFactory", daoFactory);
    }

    String ctx = request.getContextPath();

    // ---- Role, label and color (same as the main page) ----
    boolean administrative = request.isUserInRole("admin") || request.isUserInRole("secretary");

    String roleLabel = "User";
    if (request.isUserInRole("admin")) roleLabel = "Administrator";
    else if (request.isUserInRole("secretary")) roleLabel = "Secretary";
    else if (request.isUserInRole("supervisor")) roleLabel = "Supervisor";

    String accent = administrative ? "#4a5d4e" : "#3f5f5a";

    // ---- Which departments may this user see? ----
    HashSet<Integer> allowed = new HashSet<>();

    if (!administrative) {
        try (Connection conn = AppUtilities.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT departmentid FROM supervisor WHERE username = ?")) {
            ps.setString(1, request.getRemoteUser());
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    allowed.add(rs.getInt("departmentid"));
                }
            }
        }
    }

    ArrayList<Department> departments = daoFactory.getDepartmentDAO().list();

    // ---- What did the user choose? ----
    String idParam = request.getParameter("id");
    String dateParam = request.getParameter("date");

    // Edit mode: only administrative users, and only if they clicked "Edit Schedule"
    boolean editing = administrative && request.getParameter("edit") != null;

    LocalDate chosen = LocalDate.now();
    if (dateParam != null && !dateParam.isEmpty()) {
        try {
            chosen = LocalDate.parse(dateParam);
        } catch (Exception e) {
            // bad date: keep today
        }
    }

    // Pay periods run Sunday through Saturday
    LocalDate weekStart = chosen.with(TemporalAdjusters.previousOrSame(DayOfWeek.SUNDAY));

    Employee selected = null;
    String message = null;

    if (idParam != null && !idParam.isEmpty()) {
        try {
            selected = daoFactory.getEmployeeDAO().find(Integer.parseInt(idParam));
        } catch (Exception e) {
            selected = null;
        }

        if (selected == null) {
            message = "That employee could not be found.";
        }
        else if (!administrative
                && (selected.getDepartment() == null || !allowed.contains(selected.getDepartment().getId()))) {
            // Server-side check: supervisors only see their own departments
            message = "You do not have access to that employee.";
            selected = null;
        }
    }

    Shift effective = null;   // shift with this week's overrides applied
    Shift base = null;        // the plain shift, no overrides

    if (selected != null) {
        // Monday of the week is used so the override date range test matches
        effective = daoFactory.getShiftDAO().find(selected.getBadge(), weekStart.plusDays(1));
        base = daoFactory.getShiftDAO().find(selected.getBadge());
    }
%>

<!DOCTYPE html>
<html>

    <head>

        <title>Schedule Planner</title>

        <meta http-equiv="Content-Type" content="text/html;charset=utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        
        <style>
            body {
                margin: 0;
                font-family: "Segoe UI", Arial, sans-serif;
                background: #dce5d6;
                color: #2d3748;
            }
            header {
                display: flex;
                justify-content: space-between;
                align-items: center;
                padding: 14px 28px;
                background: var(--accent);
                color: white;
            }
            header h1 {
                margin: 0;
                font-size: 20px;
                color: white;
            }
            .who {
                display: flex;
                align-items: center;
                gap: 14px;
                font-size: 14px;
            }
            .chip {
                background: #ffffff;
                color: var(--accent);
                font-weight: bold;
                padding: 3px 12px;
                border-radius: 999px;
            }
            .logout {
                color: #ffffff;
                border: 1px solid #ffffff;
                padding: 5px 14px;
                border-radius: 6px;
                text-decoration: none;
            }
            .logout:hover {
                background: rgba(255, 255, 255, 0.2);
            }
            main {
                max-width: 1000px;
                margin: 0 auto;
                padding: 28px;
            }
            a.back {
                color: var(--accent);
            }
            form {
                background: #ffffff;
                border: 1px solid #b9c7b1;
                border-radius: 8px;
                padding: 20px;
                margin-bottom: 20px;
            }
            label {
                margin-right: 6px;
            }
            select, input[type=date], input[type=time] {
                padding: 4px;
                font-size: 14px;
                margin-right: 16px;
            }
            input[type=submit], button {
                padding: 6px 16px;
                font-size: 14px;
            }
            table {
                width: 100%;
                border-collapse: collapse;
                background: #ffffff;
            }
            th, td {
                border: 1px solid #b9c7b1;
                padding: 8px 12px;
                text-align: left;
            }
            th {
                background: var(--accent);
                color: #ffffff;
            }
            tr.override td {
                background: #fff1cc;
            }
            tr.total td {
                font-weight: bold;
                background: #eef1ec;
            }
            .note {
                color: #4a5d4e;
                font-size: 13px;
            }
            .error {
                color: #b91c1c;
            }
        </style>
    </head>

    <body style="--accent: <%= accent %>;">

        <header>
            <h1>Schedule Planner</h1>
            <div class="who">
                <span><%= request.getRemoteUser() %></span>
                <span class="chip"><%= roleLabel %></span>
                <a class="logout" href="<%= ctx %>/main/logout.jsp">Logout</a>
            </div>
        </header>

        <main>

            <p><a class="back" href="<%= ctx %>/main/index.jsp">&larr; Back to Main Menu</a></p>

            <form action="<%= ctx %>/main/schedulePlanner.jsp" method="get">

                <label for="id">Employee:</label>
                <select name="id" id="id">
                    <%
                        for (Department department : departments) {
                            if (!administrative && !allowed.contains(department.getId())) {
                                continue;
                            }
                            ArrayList<Employee> employees = daoFactory.getEmployeeDAO().list(department.getId());
                            for (Employee employee : employees) {
                                boolean isChosen = String.valueOf(employee.getId()).equals(idParam);
                    %>
                    <option value="<%= employee.getId() %>"<%= isChosen ? " selected" : "" %>>
                        <%= employee.getLastname() %>, <%= employee.getFirstname() %>
                        (<%= department.getDescription() %>)
                    </option>
                    <%
                            }
                        }
                    %>
                </select>

                <label for="date">Week of:</label>
                <input type="date" name="date" id="date" value="<%= chosen %>" />

                <input type="submit" value="Show Schedule" />

                <% if (administrative) { %>
                <input type="submit" name="edit" value="Edit Schedule" />
                <% } %>

                <p class="note">Pay periods run Sunday through Saturday. Any date in the week works.</p>

            </form>

            <% if (message != null) { %>
            <p class="error"><%= message %></p>
            <% } %>

            <% if (selected != null) { %>

            <h2>
                <%= selected.getFirstname() %> <%= selected.getLastname() %>
                - week of <%= weekStart %> to <%= weekStart.plusDays(6) %>
            </h2>

            <table>
                <tr>
                    <th>Day</th>
                    <th>Date</th>
                    <th>Shift</th>
                    <th>Lunch</th>
                    <th>Hours</th>
                    <th>Status</th>
                </tr>
                <%
                    long totalMinutes = 0;

                    for (int i = 0; i < 7; i++) {

                        LocalDate day = weekStart.plusDays(i);
                        DayOfWeek dow = day.getDayOfWeek();

                        DailySchedule eff = dayOf(effective, dow);
                        DailySchedule orig = dayOf(base, dow);

                        long mins = minutes(eff);
                        totalMinutes += mins;

                        boolean overridden = !same(eff, orig);
                %>
                <tr<%= overridden ? " class=\"override\"" : "" %>>
                    <td><%= dow.getDisplayName(TextStyle.FULL, Locale.ENGLISH) %></td>
                    <td><%= day %></td>
                    <% if (mins == 0) { %>
                    <td colspan="2">Not scheduled</td>
                    <% } else { %>
                    <td><%= fmt(eff.getShiftstart()) %> to <%= fmt(eff.getShiftstop()) %></td>
                    <td><%= fmt(eff.getLunchstart()) %> to <%= fmt(eff.getLunchstop()) %></td>
                    <% } %>
                    <td><%= String.format("%.2f", mins / 60.0) %></td>
                    <td><%= overridden ? "Override" : "" %></td>
                </tr>
                <%
                    }
                %>
                <tr class="total">
                    <td colspan="4">Total scheduled hours</td>
                    <td colspan="2"><%= String.format("%.2f", totalMinutes / 60.0) %></td>
                </tr>
            </table>

            <% if (editing) { %>

            <form id="editform" style="margin-top: 20px;">

                <h3>Edit Schedule</h3>

                <input type="hidden" name="id" value="<%= selected.getId() %>" />

                <label for="editday">Day:</label>
                <select name="day" id="editday">
                    <% for (int i = 0; i < 7; i++) {
                           LocalDate d = weekStart.plusDays(i); %>
                    <option value="<%= d %>">
                        <%= d.getDayOfWeek().getDisplayName(TextStyle.FULL, Locale.ENGLISH) %> <%= d %>
                    </option>
                    <% } %>
                </select>

                <p>
                    <label for="shiftstart">Shift start:</label>
                    <input type="time" name="shiftstart" id="shiftstart" />
                    <label for="shiftstop">Shift stop:</label>
                    <input type="time" name="shiftstop" id="shiftstop" />
                </p>

                <p>
                    <label for="lunchstart">Lunch start:</label>
                    <input type="time" name="lunchstart" id="lunchstart" />
                    <label for="lunchstop">Lunch stop:</label>
                    <input type="time" name="lunchstop" id="lunchstop" />
                </p>

                <p>
                    <label><input type="radio" name="type" value="temporary" checked /> Temporary (this week only)</label>
                    <label><input type="radio" name="type" value="recurring" /> Recurring (every week)</label>
                </p>

                <p>
                    <button type="button" onclick="
                        document.getElementById('editday').selectedIndex = 6;
                        document.getElementById('shiftstart').value = '07:00';
                        document.getElementById('shiftstop').value = '12:00';
                        document.getElementById('lunchstart').value = '00:00';
                        document.getElementById('lunchstop').value = '00:00';
                        document.getElementsByName('type')[0].checked = true;">
                        Temporary Saturday 7:00 to 12:00
                    </button>
                    <input type="submit" value="Save Changes" disabled title="Saving is added in the next step" />
                </p>

            </form>

            <% } %>

            <% } %>

        </main>

    </body>

</html>