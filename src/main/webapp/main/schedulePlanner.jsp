<%-- 
    Document   : schedulePlanner
    Created on : Nov 6, 2026, 1:42:30 PM
    Author     : Dillon
--%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html>

    <head>

        <title>Schedule Planner</title>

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
            select, input[type=date], input[type=time], input[type=text] {
                padding: 4px;
                font-size: 14px;
                margin-right: 16px;
            }
            input[type=text] {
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
            .hidden {
                display: none;
            }
        </style>

    </head>

    <body style="--accent: ${accent};"
          data-servlet="${pageContext.request.contextPath}/main/ScheduleServlet"
          data-canedit="${administrative eq true}">

        <header>
            <h1>Schedule Planner</h1>
            <div class="who">
                <span>${username}</span>
                <span class="chip">${roleLabel}</span>
                <a class="logout" href="${pageContext.request.contextPath}/main/logout.jsp">Logout</a>
            </div>
        </header>

        <main>

            <p><a class="back" href="${pageContext.request.contextPath}/main/index.jsp">&larr; Back to Main Menu</a></p>

            <form id="planner-form">

                <label for="employee">Employee:</label>
                <input type="text" id="employee" list="employee-list" placeholder="Type a name..." autocomplete="off" />
                <datalist id="employee-list"></datalist>

                <label for="date">Week of:</label>
                <input type="date" id="date" name="date" />

                <button type="submit">Show Schedule</button>
                <button type="button" id="edit-button" class="hidden">Edit Schedule</button>

                <p class="note">Pay periods run Sunday through Saturday. Any date in the week works.</p>

            </form>

            <p id="message" class="error"></p>

            <div id="schedule" class="hidden">

                <h2 id="schedule-title"></h2>

                <table>
                    <thead>
                        <tr>
                            <th>Day</th>
                            <th>Date</th>
                            <th>Shift</th>
                            <th>Lunch</th>
                            <th>Hours</th>
                            <th>Status</th>
                        </tr>
                    </thead>
                    <tbody id="schedule-body"></tbody>
                    <tfoot>
                        <tr class="total">
                            <td colspan="4">Total scheduled hours</td>
                            <td colspan="2" id="schedule-total"></td>
                        </tr>
                    </tfoot>
                </table>

                <form id="edit-form" class="hidden" style="margin-top: 20px;">

                    <h3>Edit Schedule</h3>

                    <label for="editday">Day:</label>
                    <select id="editday" name="day"></select>

                    <p>
                        <label for="shiftstart">Shift start:</label>
                        <input type="time" id="shiftstart" name="shiftstart" />
                        <label for="shiftstop">Shift stop:</label>
                        <input type="time" id="shiftstop" name="shiftstop" />
                    </p>

                    <p>
                        <label for="lunchstart">Lunch start:</label>
                        <input type="time" id="lunchstart" name="lunchstart" />
                        <label for="lunchstop">Lunch stop:</label>
                        <input type="time" id="lunchstop" name="lunchstop" />
                    </p>

                    <p>
                        <label><input type="radio" name="type" value="temporary" checked /> Temporary (this week only)</label>
                        <label><input type="radio" name="type" value="recurring" /> Recurring (every week)</label>
                    </p>

                    <p>
                        <button type="button" id="saturday-button">Temporary Saturday 7:00 to 12:00</button>
                        <button type="submit" disabled title="Saving is added in the next step">Save Changes</button>
                    </p>

                </form>

            </div>

        </main>

        <script type="text/javascript">
            var Planner = (function () {

                var servlet;
                var canEdit;
                var employeeIds = {};   // text shown in the list -> employee id

                // Today's date as yyyy-mm-dd in the user's own time zone
                function today() {
                    var d = new Date();
                    var month = ("0" + (d.getMonth() + 1)).slice(-2);
                    var day = ("0" + d.getDate()).slice(-2);
                    return d.getFullYear() + "-" + month + "-" + day;
                }

                function showMessage(text) {
                    $("#message").text(text);
                }

                function hours(minutes) {
                    return (minutes / 60).toFixed(2);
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

                // Show one employee's week
                function loadWeek() {

                    showMessage("");

                    var id = findEmployeeId($("#employee").val());

                    if (id === null) {
                        showMessage("Please pick an employee from the list.");
                        return;
                    }

                    $.getJSON(servlet, { action: "week", id: id, date: $("#date").val() })
                        .done(function (week) {

                            if (week.error) {
                                $("#schedule").addClass("hidden");
                                showMessage(week.error);
                                return;
                            }

                            $("#schedule-title").text(week.employee + " - week of " + week.weekstart + " to " + week.weekend);

                            var body = $("#schedule-body").empty();
                            var editDay = $("#editday").empty();

                            week.days.forEach(function (d) {

                                var row = $("<tr>");

                                if (d.override) {
                                    row.addClass("override");
                                }

                                row.append($("<td>").text(d.day));
                                row.append($("<td>").text(d.date));

                                if (d.minutes === 0) {
                                    row.append($("<td>").attr("colspan", 2).text("Not scheduled"));
                                }
                                else {
                                    row.append($("<td>").text(d.shiftstart + " to " + d.shiftstop));
                                    row.append($("<td>").text(d.lunchstart + " to " + d.lunchstop));
                                }

                                row.append($("<td>").text(hours(d.minutes)));
                                row.append($("<td>").text(d.override ? "Override" : ""));

                                body.append(row);

                                editDay.append($("<option>").val(d.date).text(d.day + " " + d.date));
                            });

                            $("#schedule-total").text(hours(week.totalminutes));
                            $("#schedule").removeClass("hidden");
                        })
                        .fail(function () {
                            showMessage("The schedule could not be loaded.");
                        });
                }

                return {

                    init: function () {

                        servlet = $("body").data("servlet");
                        canEdit = ($("body").data("canedit") === true);

                        $("#date").val(today());

                        // The Edit button exists for administrative users only
                        if (canEdit) {
                            $("#edit-button").removeClass("hidden");
                        }

                        $("#planner-form").on("submit", function (event) {
                            event.preventDefault();
                            loadWeek();
                        });

                        $("#edit-button").on("click", function () {
                            if ($("#schedule").hasClass("hidden")) {
                                showMessage("Show a schedule first, then click Edit Schedule.");
                                return;
                            }
                            $("#edit-form").toggleClass("hidden");
                        });

                        // Common change: a temporary Saturday schedule from 7:00am to 12:00pm
                        $("#saturday-button").on("click", function () {
                            $("#editday option:last").prop("selected", true);
                            $("#shiftstart").val("07:00");
                            $("#shiftstop").val("12:00");
                            $("#lunchstart").val("00:00");
                            $("#lunchstop").val("00:00");
                            $("input[name=type][value=temporary]").prop("checked", true);
                        });

                        $("#edit-form").on("submit", function (event) {
                            event.preventDefault();
                        });

                        loadEmployees();
                    }

                };

            }());

            $(Planner.init);
        </script>

    </body>

</html>