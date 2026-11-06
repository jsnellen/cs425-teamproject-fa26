<%@page import="edu.jsu.mcis.cs425.tas_fa26.Employee"%>
<%@page import="java.util.List"%>
<%@page import="java.util.ArrayList"%>
<%@page import="edu.jsu.mcis.cs425.teamproject.AppUtilities"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.dao.DAOFactory"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.dao.*"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%!
    DAOFactory daoFactory;
%>
<%
    if (session.getAttribute("daoFactory") == null) {
        System.err.println("*** Creating New DAOFactory Instance ...");
        daoFactory = new DAOFactory(AppUtilities.getConnection());
        session.setAttribute("daoFactory", daoFactory);
    }
    else {
        daoFactory = (DAOFactory) session.getAttribute("daoFactory");
    }
    String ctx = request.getContextPath();
    // Figure out what role is logged it
    boolean administrative = request.isUserInRole("admin") || request.isUserInRole("secretary");
    boolean supervisor = request.isUserInRole("supervisor");
    
    String roleLabel = "User";
    if (request.isUserInRole("admin")) roleLabel = "Administrator";
    else if (request.isUserInRole("secretary")) roleLabel = "Secretary";
    else if (request.isUserInRole("supervisor")) roleLabel = "Supervisor";
    
    String accent = administrative ? "#4a5d4e" : "#3f5f5a";
    
    //Menu Items : {title, desc, path, whether or not to open in a new tab}
    String [] punchEditing = {"Punch Editing", "Manually clock an employee in or out, or view their punch"
            + "history for the week.", "/main/punchediting.jsp", "no"};
    String [] addEmployee = {"Add New Employee", "Add a new employee to the system.", "/main/addemployee.jsp", "no"};
    String [] badgeLabels = {"Print Badge Label", "Print personalized bar code label for employee badges.", "/main/ReportServlet?report=badgereport", "yes"};
    String [] employeeInfo = {"View Employee Information", "View an employee's name, department,"
            + "type, shift class, or active status.", "/main/employeeInfo.jsp", "no"};
    String[] dailyReport = {"Daily Report","See which employees are present or absent at a given date and time, "
            + "by department and type.","/main/dailyreport.jsp", "no"};
    String[] attendance = {"Attendance Reports","Produce weekly Time Cards and the Hours Summary.","/main/attendance.jsp", "no"};
    String[] schedulePlanner = {"Weekly Schedule Planner","Add or change employees' weekly work schedules.",
        "/main/schedulePlanner.jsp", "no"};
    // Testing adding a test edit map to the main Menu
    String[] editEmployee = {"Edit Employee Information", "Quick link to test editing employee personal profiles (George Chapell).", "/EditEmployeeServlet?id=1", "no"};
    //Build the list of the roles
    List<String []> items = new ArrayList<>();
    
    if (administrative) {
        items.add(punchEditing);
        items.add(addEmployee);
        items.add(badgeLabels);
        items.add(employeeInfo);
        items.add(editEmployee);
        items.add(schedulePlanner);
        items.add(attendance);
        items.add(dailyReport);
    }
    else if (supervisor) {
        items.add(dailyReport);
        items.add(attendance);
        items.add(schedulePlanner);
    }
%>
<!DOCTYPE html>
<html>

    <head>

        <title>Time and Attendance System - Main Menu</title>

        <meta http-equiv="Content-Type" content="text/html;charset=utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">

        <script type="text/javascript" src="<%= request.getContextPath()%>/main/scripts/jquery-4.0.0.min.js"></script>
        <script type="text/javascript" src="<%= request.getContextPath()%>/main/scripts/script.js"></script>
        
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
                color: #ffffff;
                border-bottom: 3px solid var(--accent);
            }
            header h1 {
                margin: 0;
                font-size: 20px;
                color: #ffffff;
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
            main h2 {
                margin: 0 0 4px;
                color: #2d3748
            }
            .sub {
                color: #2d3748;
                margin: 0 0 24px;
            }
            .grid {
                display: grid;
                gap: 16px;
                grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
            }
            .card {
                display: flex;
                gap: 14px;
                background: #ffffff;
                padding: 18px;
                border-radius: 12px;
                border: 1px solid #b9c7b1;
                text-decoration: none;
                color: inherit;
            }
            .card:hover {
                border-color: var(--accent);
                transform: translateY(-2px);
            }
            .card .title {
                display: block;
                font-weight: bold;
                font-size: 16px;
                margin-bottom: 4px;
                color: var(--accent);
            }
            .card .desc {
                display: block;
                font-size: 13px;
                color: #2d3748;
                line-height: 1.4;
            }
            .none {
                color: #b91c1c;
            }
            footer {
                text-align: center;
                color: #4a5d4e;
                font-size: 12px;
                padding: 20px;
            }
        </style>

    </head>

        <body style="--accent: <%= accent %>;">

        <header>
            <h1>Time and Attendance System</h1>
            <div class="who">
                <span><%= request.getRemoteUser() %></span>
                <span class="chip"><%= roleLabel %></span>
                <a class="logout" href="<%= ctx %>/main/logout.jsp">Logout</a>
            </div>
        </header>

        <main>

            <h2>Main Menu</h2>
            <p class="sub">Choose a feature to get started.</p>

            <% if (items.isEmpty()) { %>
            <p class="none">Your account has no role that gives access to any features. Please contact the system administrator.</p>
            <% } %>

            <div class="grid">
                <% for (String[] item : items) { %>
                <a class="card" href="<%= ctx + item[2] %>"<%= item[3].equals("yes") ? " target=\"_blank\"" : "" %>>
                    <span>
                        <span class="title"><%= item[0] %></span>
                        <span class="desc"><%= item[1] %></span>
                    </span>
                </a>
                <% } %>
            </div>
            
            <!--<div style="margin-top: 28px; color: #2d3748; font-size: 13px;">
                Test links:
                <a href="EditEmployeeServlet?id=1" style="color: #4a5d4e;">Test Edit Employee (George Chapell)</a>
            </div> -->

        </main>
            
            <p>
            Click <a target="_blank" href="<%= request.getContextPath()%>/main/ReportServlet?report=badgereport">here</a> to run a report, which opens in a new window/tab.  (This tests the JasperReport libraries and database connectivity.)
        </p>
        
        <p>
            A sample employee badge from the TAS database: <strong><%= daoFactory.getBadgeDAO().find("67637925").toString() %></strong>. (This tests the TAS libraries and database connectivity.)
        </p>

        <footer id="version"></footer>
        
        <script type="text/javascript">
            $(App.init);
        </script>

    </body>

</html>