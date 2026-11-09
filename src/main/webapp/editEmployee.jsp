<%-- 
    Document   : editEmployee
    Created on : Nov 2, 2026, 2:12:39 PM
    Author     : Eli
--%>

<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html>
    <head>
        <meta http-equiv="Content-Type" content="text/html; charset=UTF-8">
        <title>Edit Employee Information</title>
        <link rel="stylesheet" type="text/css" href="main/scripts/script.js">
        <style>
            body {
                font-family: Arial, sans-serif;
                background-color: #e5ecd9;
                color: #333333;
                margin: 0;
                padding: 0;
            }
            .header-banner {
                background-color: #435d49;
                color: #ffffff;
                padding: 15px 30px;
                font-size: 20px;
                font-weight: bold;
                margin-bottom: 25px;
                box-shadow: 0 2px 5px rgba(0,0,0,0.1);
            }
            .container {
                max-width: 750px;
                margin: 0 auto;
                padding: 0 20px 40px 20px;
            }
            h2 {
                color: #435d49;
                margin-top: 0;
                border-bottom: 2px solid #435d49;
                padding-bottom: 8px;
            }
            fieldset{
                background-color: #f9faf7;
                border: 1px solid #cbd5e1;
                border-radius: 8px;
                padding: 20px;
                margin-bottom: 20px;
                box-shadow: 0 2px 4px rgba(0,0,0,0.04);
            }
            legend{
                color: #435d49;
                padding: 0 8px;
                font-weight: bold;
            }
            label{
                display: inline-block;
                width: 180px;
                font-weight: bold;
                color: #4a5568;
            }
            input[type="text"], input[type="date"], select {
                padding: 6px 10px;
                border: 1px solid #cbd5e1;
                border-radius: 4px;
                width: 250px;
                box-sizing: border-box;
            }
            input[type="submit"] {
                background-color: #435d49;
                color: white;
                border: none;
                padding: 10px 20px;
                font-weight: bold;
                border-radius: 4px;
                cursor: pointer;
                box-shadow: 0 2px 4px rgba(0,0,0,0.1);
            }
            input[type="submit"]:hover {
                background-color: #354a3a;
            }
            input[type="reset"], .cancel-btn {
                background-color: #ffffff;
                color: #435d49;
                border: 1px solid #435d49;
                padding: 9px 20px;
                font-weight: bold;
                border-radius: 4px;
                cursor: pointer;
                text-decoration: none;
                margin-left: 10px;
                display: inline-block;
            }
            input[type="reset"]:hover, .cancel-btn:hover {
                background-color: #f0f4f1;
            }
            
            .alert-box{
                padding: 12px;
                border-radius: 6px;
                margin-bottom: 15px;
                font-weight: bold;
            }
        </style>
    </head>
    <body>
        <!-- Top banner matching the main menu header color theme -->
        <div class="header-banner">
            Time and Attendance System
        </div>

        <!-- Layout container matching your max-width style definitions -->
        <div class="container">
            <h2>Administrative Console: Edit Employee Information</h2>

            <%-- These will display feedback messages sent back from your Java Servlet --%>
            <% if (request.getAttribute("successMessage") != null) { %>
                <div style="color: green; font-weight: bold; margin-bottom: 15px;">
                    <%= request.getAttribute("successMessage") %>
                </div>
            <% } %>
            <% if (request.getAttribute("errorMessage") != null) { %>
                <div style="color: red; font-weight: bold; margin-bottom: 15px;">
                    <%= request.getAttribute("errorMessage") %>
                </div>
            <% } %>

            <!-- Read-only stats -->
            <fieldset style="margin-bottom: 20px;">
                <legend><strong>Employee Real-Time Status</strong></legend>
                <p>
                    <strong>Current Status:</strong> 
                    <span style="font-weight: bold; color: ${isClockedIn ? 'green' : 'red'};">
                        ${isClockedIn ? 'CLOCKED IN' : 'CLOCKED OUT'}
                    </span>
                </p>
                <p>
                    <strong>Lifetime Absenteeism:</strong> 
                    <span style="font-weight: bold; color: #333;">${lifetimeAbsenteeism}%</span>
                </p>
            </fieldset>

            <!-- Entering and editing data -->
            <form action="EditEmployeeServlet" method="POST">
                
                <%-- Hidden field to keep track of which employee ID we are editing --%>
                <input type="hidden" name="employeeId" value="${employee.id}">

                <fieldset style="margin-bottom: 15px;">
                    <legend><strong>Personal Information</strong></legend>
                    <label>First Name: </label>
                    <input type="text" name="firstName" value="${employee.firstname}" required><br><br>
                    
                    <label>Middle Name: </label>
                    <input type="text" name="middleName" value="${employee.middlename}"><br><br>
                    
                    <label>Last Name: </label>
                    <input type="text" name="lastName" value="${employee.lastname}" required><br><br>
                </fieldset>

                <fieldset style="margin-bottom: 15px;">
                    <legend><strong>Contact Information</strong></legend>
                    <label>Main Phone Number: </label>
                    <input type="text" name="mainPhone" value="${employee.mainphone}"><br><br>
                    
                    <label>Home Phone Number: </label>
                    <input type="text" name="homePhone" value="${employee.homephone}"><br><br>
                    
                    <label>Emergency Phone Number: </label>
                    <input type="text" name="emergencyPhone" value="${employee.emergencyphone}"><br><br>
                </fieldset>

                <fieldset style="margin-bottom: 15px;">
                    <legend><strong>Employment Details</strong></legend>
                    
                    <label>Start Date: </label>
                    <%-- Format should be YYYY-MM-DD for standard HTML5 date inputs --%>
                    <input type="date" name="startDate" value="${employeeStartDateFormatted}"><br><br>

                    <label>Employee Type: </label>
                    <select name="employeeTypeId">
                        <option value="1" ${employee.employeetypeid == 1 ? 'selected' : ''}>Full-Time Employee</option>
                        <option value="0" ${employee.employeetypeid == 0 ? 'selected' : ''}>Temporary Employee</option>
                    </select><br><br>

                    <label>Department: </label>
                    <select name="departmentId">
                        <option value="1" ${employee.departmentid == 1 ? 'selected' : ''}>Assembly</option>
                        <option value="2" ${employee.departmentid == 2 ? 'selected' : ''}>Cleaning</option>
                        <option value="3" ${employee.departmentid == 3 ? 'selected' : ''}>Warehouse</option>
                        <option value="4" ${employee.departmentid == 4 ? 'selected' : ''}>Grinding</option>
                        <option value="5" ${employee.departmentid == 5 ? 'selected' : ''}>Hafting</option>
                        <option value="6" ${employee.departmentid == 6 ? 'selected' : ''}>Office</option>
                        <option value="7" ${employee.departmentid == 7 ? 'selected' : ''}>Press</option>
                        <option value="8" ${employee.departmentid == 8 ? 'selected' : ''}>Shipping</option>
                        <option value="9" ${employee.departmentid == 9 ? 'selected' : ''}>Tool and Die</option>
                        <option value="10" ${employee.departmentid == 10 ? 'selected' : ''}>Maintenance</option>
                    </select><br><br>

                    <label>Work Shift: </label>
                    <select name="shiftId">
                        <option value="1" ${employee.shiftid == 1 ? 'selected' : ''}>Shift 1</option>
                        <option value="2" ${employee.shiftid == 2 ? 'selected' : ''}>Shift 2</option>
                        <option value="3" ${employee.shiftid == 3 ? 'selected' : ''}>Shift 1 Early Lunch</option>
                        <option value="4" ${employee.shiftid == 4 ? 'selected' : ''}>Shift 3</option>
                    </select><br><br>

                    <label>Account Status: </label>
                    <select name="status">
                        <%-- If inactive timestamp is null, the employee is Active --%>
                        <option value="active" ${employee.inactive == null ? 'selected' : ''}>Active</option>
                        <option value="inactive" ${employee.inactive != null ? 'selected' : ''}>Inactive</option>
                    </select><br><br>
                </fieldset>

                <fieldset style="margin-bottom: 20px; background-color: #fff3cd; border: 1px solid #ffeba2;">
                    <legend><strong>Administrative Overrides</strong></legend>
                    <label>
                        <input type="checkbox" name="resetAbsenteeism" value="true"> 
                    <strong>Reset employee's lifetime absenteeism to zero</strong> (e.g., for returning employee)
                </label>
            </fieldset>

            <input type="submit" value="Update Account Information" style="padding: 10px 20px; font-weight: bold; cursor: pointer;">
            <a href="SelectEmployeeServlet" style="margin-left: 15px;">Cancel and Return to Roster</a>

        </form>
    </body>
</html>
