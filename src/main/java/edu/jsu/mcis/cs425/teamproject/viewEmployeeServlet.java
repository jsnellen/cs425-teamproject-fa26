/**
 *
 * @author Dillon
 */
package edu.jsu.mcis.cs425.teamproject;

import com.github.cliftonlabs.json_simple.JsonArray;
import com.github.cliftonlabs.json_simple.JsonObject;
import com.github.cliftonlabs.json_simple.Jsonable;
import edu.jsu.mcis.cs425.tas_fa26.Department;
import edu.jsu.mcis.cs425.tas_fa26.Employee;
import edu.jsu.mcis.cs425.tas_fa26.EmployeeType;
import edu.jsu.mcis.cs425.tas_fa26.dao.DAOFactory;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

@WebServlet(name = "viewEmployeeServlet", urlPatterns = {"/main/viewEmployeeServlet"})
public class viewEmployeeServlet extends HttpServlet {

    private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        // Employee information is for administrative users only
        if (!isAdministrative(request)) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN, "You do not have access to this feature.");
            return;
        }

        String action = request.getParameter("action");

        // No action: this is the entry point from the menu. Hand the page what it shows.
        if (action == null) {
            request.setAttribute("username", request.getRemoteUser());
            request.setAttribute("roleLabel", getRoleLabel(request));
            request.setAttribute("accent", "#4a5d4e");
            request.getRequestDispatcher("/viewEmployee.jsp").forward(request, response);
            return;
        }

        // Otherwise the page's JavaScript is asking for data: answer with JSON
        Jsonable result;

        try {
            DAOFactory daoFactory = getDAOFactory(request);

            if (action.equals("employees")) {
                result = listEmployees(daoFactory);
            }
            else if (action.equals("employee")) {
                result = getEmployee(request, daoFactory);
            }
            else {
                result = error("Unknown action.");
            }
        }
        catch (Exception e) {
            e.printStackTrace();
            result = error("The employee information could not be loaded.");
        }

        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        response.getWriter().println(result.toJson());
    }

    // ---- Every employee, in alphabetical order ----

    private Jsonable listEmployees(DAOFactory daoFactory) {

        JsonArray list = new JsonArray();

        for (Department department : daoFactory.getDepartmentDAO().list()) {
            for (Employee employee : daoFactory.getEmployeeDAO().list(department.getId())) {
                JsonObject item = new JsonObject();
                item.put("id", employee.getId());
                item.put("name", employee.getLastname() + ", " + employee.getFirstname());
                item.put("department", department.getDescription());
                list.add(item);
            }
        }

        // Alphabetical by name (last name first)
        list.sort((a, b) -> ((String) ((JsonObject) a).get("name"))
                .compareToIgnoreCase((String) ((JsonObject) b).get("name")));

        return list;
    }

    // ---- One employee's information ----

    private Jsonable getEmployee(HttpServletRequest request, DAOFactory daoFactory) {

        String idParam = request.getParameter("id");

        if (idParam == null || idParam.isEmpty()) {
            return error("Please choose an employee.");
        }

        Employee employee = daoFactory.getEmployeeDAO().find(Integer.parseInt(idParam));

        if (employee == null) {
            return error("That employee could not be found.");
        }

        JsonObject info = new JsonObject();

        info.put("id", employee.getId());
        info.put("badge", (employee.getBadge() == null) ? "" : employee.getBadge().getId());
        info.put("firstname", blank(employee.getFirstname()));
        info.put("middlename", blank(employee.getMiddlename()));
        info.put("lastname", blank(employee.getLastname()));
        info.put("department", (employee.getDepartment() == null) ? "" : employee.getDepartment().getDescription());
        info.put("employeetype", typeLabel(employee.getEmployeetype()));
        info.put("shift", (employee.getShift() == null) ? "" : employee.getShift().getDescription());
        info.put("status", isActive(employee) ? "Active" : "Inactive");
        info.put("active", (employee.getActive() == null) ? "" : employee.getActive().format(DATE));
        info.put("inactive", (employee.getInactive() == null) ? "" : employee.getInactive().format(DATE));
        info.put("mainphone", blank(employee.getMainphone()));

        return info;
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
        return request.isUserInRole("admin") ? "Administrator" : "Secretary";
    }

    // Active until the inactive date is reached (no inactive date means still active)
    private boolean isActive(Employee employee) {
        LocalDateTime inactive = employee.getInactive();
        return inactive == null || inactive.isAfter(LocalDateTime.now());
    }

    // FULL_TIME becomes "Full Time"
    private String typeLabel(EmployeeType type) {
        if (type == null) {
            return "";
        }
        String[] words = type.name().toLowerCase().split("_");
        StringBuilder label = new StringBuilder();
        for (String word : words) {
            if (label.length() > 0) {
                label.append(" ");
            }
            label.append(Character.toUpperCase(word.charAt(0))).append(word.substring(1));
        }
        return label.toString();
    }

    private String blank(String value) {
        return (value == null) ? "" : value;
    }

    private JsonObject error(String message) {
        JsonObject result = new JsonObject();
        result.put("error", message);
        return result;
    }

}
