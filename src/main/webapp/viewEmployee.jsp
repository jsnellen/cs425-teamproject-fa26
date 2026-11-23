<%-- 
    Document   : viewEmployee
    Created on : Nov 18, 2026, 12:27:15 PM
    Author     : Dillon
--%>

<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html>

    <head>

        <title>Employee Information</title>

        <meta http-equiv="Content-Type" content="text/html;charset=utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">

        <script type="text/javascript" src="${pageContext.request.contextPath}/main/scripts/jquery-4.0.0.min.js"></script>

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
            input[type=text] {
                padding: 4px;
                font-size: 14px;
                margin-right: 16px;
                width: 300px;
            }
            button {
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
            td.label {
                width: 200px;
                font-weight: bold;
                background: #eef1ec;
            }
            .error {
                color: #b91c1c;
            }
            .hidden {
                display: none;
            }
        </style>

    </head>

    <body style="--accent: ${accent};"
          data-servlet="${pageContext.request.contextPath}/main/viewEmployeeServlet">

        <header>
            <h1>Employee Information</h1>
            <div class="who">
                <span>${username}</span>
                <span class="chip">${roleLabel}</span>
                <a class="logout" href="${pageContext.request.contextPath}/main/logout.jsp">Logout</a>
            </div>
        </header>

        <main>

            <p><a class="back" href="${pageContext.request.contextPath}/main/index.jsp">&larr; Back to Main Menu</a></p>

            <form id="view-form">

                <label for="employee">Select Associate:</label>
                <input type="text" id="employee" list="employee-list" placeholder="Type a name..." autocomplete="off" />
                <datalist id="employee-list"></datalist>

                <button type="submit">Retrieve Employee Information</button>

            </form>

            <p id="message" class="error"></p>

            <div id="details" class="hidden">

                <h2 id="details-title"></h2>

                <table>
                    <tbody id="details-body"></tbody>
                </table>

            </div>

        </main>

        <script type="text/javascript">
            var viewEmployee = (function () {

                var servlet;
                var employeeIds = {};   // text shown in the list -> employee id

                function showMessage(text) {
                    $("#message").text(text);
                }

                // Fill the type-ahead list from the servlet
                function loadEmployees() {

                    $.getJSON(servlet, { action: "employees" })
                        .done(function (employees) {

                            if (employees.error) {
                                showMessage(employees.error);
                                return;
                            }

                            var list = $("#employee-list").empty();
                            employeeIds = {};

                            employees.forEach(function (e) {
                                var label = e.name + " (" + e.department + ")";
                                employeeIds[label] = e.id;
                                list.append($("<option>").val(label));
                            });
                        })
                        .fail(function () {
                            showMessage("The employee list could not be loaded.");
                        });
                }

                // Turn what was typed into an employee id: an exact match,
                // or a partial match that fits exactly one employee
                function findEmployeeId(text) {

                    text = text.trim().toLowerCase();

                    if (text === "") {
                        return null;
                    }

                    var labels = Object.keys(employeeIds);

                    var matches = labels.filter(function (label) {
                        return label.toLowerCase() === text;
                    });

                    if (matches.length === 0) {
                        matches = labels.filter(function (label) {
                            return label.toLowerCase().indexOf(text) !== -1;
                        });
                    }

                    return (matches.length === 1) ? employeeIds[matches[0]] : null;
                }

                // Show one employee's information
                function showEmployee(e) {

                    var name = e.firstname + " " + (e.middlename ? e.middlename + " " : "") + e.lastname;

                    $("#details-title").text(name);

                    var rows = [
                        ["Employee ID", e.id],
                        ["Badge ID", e.badge],
                        ["Department", e.department],
                        ["Employee Type", e.employeetype],
                        ["Shift", e.shift],
                        ["Status", e.status],
                        ["Active Since", e.active],
                        ["Inactive Since", e.inactive],
                        ["Main Phone", e.mainphone]
                    ];

                    var body = $("#details-body").empty();

                    rows.forEach(function (r) {
                        var value = (r[1] === "" || r[1] === null) ? "-" : r[1];
                        body.append($("<tr>")
                            .append($("<td>").addClass("label").text(r[0]))
                            .append($("<td>").text(value)));
                    });

                    $("#details").removeClass("hidden");
                }

                function loadEmployee() {

                    showMessage("");

                    var id = findEmployeeId($("#employee").val());

                    if (id === null) {
                        showMessage("Please pick an employee from the list.");
                        return;
                    }

                    $.getJSON(servlet, { action: "employee", id: id })
                        .done(function (employee) {

                            if (employee.error) {
                                $("#details").addClass("hidden");
                                showMessage(employee.error);
                                return;
                            }

                            showEmployee(employee);
                        })
                        .fail(function () {
                            showMessage("The employee information could not be loaded.");
                        });
                }

                return {

                    init: function () {

                        servlet = $("body").data("servlet");

                        $("#view-form").on("submit", function (event) {
                            event.preventDefault();
                            loadEmployee();
                        });

                        loadEmployees();
                    }

                };

            }());

            $(viewEmployee.init);
        </script>

    </body>

</html>
