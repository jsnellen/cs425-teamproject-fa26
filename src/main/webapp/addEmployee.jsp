<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.util.List"%>
<%@page import="edu.jsu.mcis.cs425.tas_fa26.*"%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Add New Employee</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 25px; }
        .form-container { max-width: 500px; }
        .form-group { margin-bottom: 14px; }
        label { display: block; font-weight: bold; margin-bottom: 4px; }
        input[type="text"], input[type="tel"], input[type="date"], select {
            width: 100%; padding: 8px; box-sizing: border-box;
        }
        .alert-success {
            background-color: #d4edda; color: #155724; border: 1px solid #c3e6cb;
            padding: 12px; border-radius: 4px; margin-bottom: 16px;
        }
        .alert-error {
            background-color: #f8d7da; color: #721c24; border: 1px solid #f5c6cb;
            padding: 12px; border-radius: 4px; margin-bottom: 16px;
        }
        .btn-group { margin-top: 18px; }
        button { padding: 10px 18px; cursor: pointer; margin-right: 10px; }
    </style>
</head>
<body>
    <div class="form-container">
        <h2>Add New Employee</h2>

        <%-- Shows if the new Employe was created successfully or not --%>
        <% if (request.getAttribute("successMessage") != null) { %>
            <div class="alert-success"><%= request.getAttribute("successMessage") %></div>
        <% } %>
        <% if (request.getAttribute("errorMessage") != null) { %>
            <div class="alert-error"><%= request.getAttribute("errorMessage") %></div>
        <% } %>

        <form action="${pageContext.request.contextPath}/main/AddEmployeeServlet" method="POST">
            
            <div class="form-group">
                <label for="firstName">First Name *:</label>
                <input type="text" id="firstName" name="firstName" required>
            </div>

            <div class="form-group">
                <label for="middleName">Middle Name:</label>
                <input type="text" id="middleName" name="middleName">
            </div>

            <div class="form-group">
                <label for="lastName">Last Name *:</label>
                <input type="text" id="lastName" name="lastName" required>
            </div>

            <div class="form-group">
                <label for="mainPhone">Main Phone *:</label>
                <input type="tel" id="mainPhone" name="mainPhone" required>
            </div>

            <div class="form-group">
                <label for="homePhone">Home Phone:</label>
                <input type="tel" id="homePhone" name="homePhone">
            </div>

            <div class="form-group">
                <label for="emergencyPhone">Emergency Phone *:</label>
                <input type="tel" id="emergencyPhone" name="emergencyPhone" required>
            </div>

            <div class="form-group">
                <label for="startDate">Start Date *:</label>
                <input type="date" id="startDate" name="startDate" required>
            </div>

            <%-- Dynamically populated from DAOs --%>
            <div class="form-group">
                <label for="employeeType">Employee Type *:</label>
                <select id="employeeType" name="employeeType" required>
                    <option value="">-- Select Employee Type --</option>
                    <%
                        EmployeeType[] types = (EmployeeType[]) request.getAttribute("employeeTypeList");
                        if (types != null) {
                            for (EmployeeType type : types) {
                    %>
                        <option value="<%= type.name() %>"><%= type.toString() %></option>
                    <%
                            }
                        }
                    %>
                </select>
            </div>

            <div class="form-group">
                <label for="departmentId">Department *:</label>
                <select id="departmentId" name="departmentId" required>
                    <option value="">-- Select Department --</option>
                    <%
                        List<Department> departments = (List<Department>) request.getAttribute("departmentList");
                        if (departments != null) {
                            for (Department dept : departments) {
                    %>
                        <option value="<%= dept.getId() %>"><%= dept.getDescription() %></option>
                    <%
                            }
                        }
                    %>
                </select>
            </div>

            <div class="form-group">
                <label for="shiftId">Work Shift *:</label>
                <select id="shiftId" name="shiftId" required>
                    <option value="">-- Select Work Shift --</option>
                    <%
                        List<Shift> shifts = (List<Shift>) request.getAttribute("shiftList");
                        if (shifts != null) {
                            for (Shift shift : shifts) {
                    %>
                        <option value="<%= shift.getId() %>"><%= shift.getDescription() %></option>
                    <%
                            }
                        }
                    %>
                </select>
            </div>

            <div class="btn-group">
                <button type="reset">Reset</button>
                <button type="submit">Create Employee</button>
            </div>
        </form>
    </div>
</body>
</html>
