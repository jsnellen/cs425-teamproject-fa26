<%@page import="edu.jsu.mcis.cs425.teamproject.AppUtilities"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.dao.DAOFactory"%>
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
%>
<!DOCTYPE html>
<html>

    <head>

        <title>Main Page</title>

        <meta http-equiv="Content-Type" content="text/html;charset=utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">

        <script type="text/javascript" src="<%= request.getContextPath()%>/main/scripts/jquery-4.0.0.min.js"></script>
        <script type="text/javascript" src="<%= request.getContextPath()%>/main/scripts/script.js"></script>

    </head>

    <body>
        
        <a href="EditEmployeeServlet?id=1">Test Edit Employee (George Chapell)</a>

        <p>Congratulations, you have logged in successfully!</p>

        <p>
            Click <a target="_blank" href="<%= request.getContextPath()%>/main/ReportServlet?report=badgereport">here</a> to run a report, which opens in a new window/tab.  (This tests the JasperReport libraries and database connectivity.)
        </p>
        
        <p>
            A sample employee badge from the TAS database: <strong><%= daoFactory.getBadgeDAO().find("67637925").toString() %></strong>. (This tests the TAS libraries and database connectivity.)
        </p>

        <p>Your username is: <%= request.getRemoteUser()%></p>
        <p>Your host name/address is: <%= request.getRemoteHost()%></p>
        <p>Your context path is: <%= request.getContextPath()%></p>

        <p id="version"></p>

        <%
            if (request.isUserInRole("admin")) {
        %>

        <p>You have been assigned the ADMINISTRATOR role.</p>

        <%
        } else if (request.isUserInRole("secretary")) {
        %>

        <p>You have been assigned the SECRETARY role.</p>

        <%
        } else if (request.isUserInRole("supervisor")) {
        %>

        <p>You have been assigned the SUPERVISOR role.</p>

        <%
        }
        %>

        <input type="button" value="Logout" onclick="window.open('<%= request.getContextPath()%>/main/logout.jsp', '_self', false);" />

        <script type="text/javascript">
            $(App.init);
        </script>

    </body>

</html>