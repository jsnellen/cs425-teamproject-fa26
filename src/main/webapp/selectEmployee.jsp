<%@page import="java.util.List"%>
<%@page import="java.util.Map"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html>
    <head>
        <meta http-equiv="Content-Type" content="text/html; charset=UTF-8">
        <title>Select Employee to Edit</title>
    </head>
    <body>
        <h2>Administrative Console: Select Employee</h2>
        
        <%-- Displaying manual runtime message logging logs if they exist --%>
        <% if (request.getAttribute("errorMessage") != null) { %>
            <div style="color: red; font-weight: bold; margin-bottom: 15px;">
                <%= request.getAttribute("errorMessage") %>
            </div>
        <% } %>

        <!-- Form passes the selected ID dynamically using the web application's absolute root context path -->
        <form action="${pageContext.request.contextPath}/main/EditEmployeeServlet" method="GET">

            <fieldset style="padding: 20px; width: 400px;">
                <legend><strong>Choose Employee</strong></legend>
                <label for="employeeDropdown">Select an Employee: </label>
                <select name="id" id="employeeDropdown" required style="padding: 5px; width: 250px;">
                    <option value="">-- Choose from Roster --</option>
                    
                    <%-- Standard scriptlet loop using data structures already built --%>
                    <% 
                        List<Map<String, String>> employeeList = (List<Map<String, String>>) request.getAttribute("employeeList");
                        if (employeeList != null) {
                            for (Map<String, String> emp : employeeList) {
                    %>
                        <option value="<%= emp.get("id") %>">
                            <%= emp.get("name") %> (ID: <%= emp.get("id") %>)
                        </option>
                    <% 
                            }
                        }
                    %>
                    
                </select>
                <br><br>
                <input type="submit" value="Open Edit Profile" style="padding: 8px 15px; font-weight: bold; cursor: pointer;">
                <a href="${pageContext.request.contextPath}/main/index.jsp" style="margin-left: 15px;">Cancel and Return Home</a>
            </fieldset>
        </form>
    </body>
</html>
