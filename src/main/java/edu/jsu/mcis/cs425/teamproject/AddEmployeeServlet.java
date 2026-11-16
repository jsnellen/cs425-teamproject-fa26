package edu.jsu.mcis.cs425.teamproject;

import java.io.IOException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeParseException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.util.HashMap;
import java.util.Map;

import edu.jsu.mcis.cs425.tas_fa26.*;
import edu.jsu.mcis.cs425.tas_fa26.dao.*;

/**
 *
 * @author Eli
 */
@WebServlet(name = "AddEmployeeServlet", urlPatterns = {"/main/AddEmployeeServlet"})
public class AddEmployeeServlet extends HttpServlet {

    private DAOFactory getDAOFactory(HttpServletRequest request) {
        HttpSession session = request.getSession();
        DAOFactory daoFactory = (DAOFactory) session.getAttribute("daoFactory");

        if (daoFactory == null) {
            daoFactory = new DAOFactory(AppUtilities.getConnection());
            session.setAttribute("daoFactory", daoFactory);
        }
        return daoFactory;
    }

    /**
     * Loads Department, Shift, and EmployeeType options dynamically (no hardcoding).
     */
    private void populateDropdowns(HttpServletRequest request, DAOFactory daoFactory) {
        try {
            DepartmentDAO departmentDAO = daoFactory.getDepartmentDAO();
            ShiftDAO shiftDAO = daoFactory.getShiftDAO();

            // Verify whether DepartmentDAO/ShiftDAO use .list() or .findAll() in NetBeans
            request.setAttribute("departmentList", departmentDAO.list());
            request.setAttribute("shiftList", shiftDAO.list());
            request.setAttribute("employeeTypeList", EmployeeType.values());
        } catch (Exception e) {
            request.setAttribute("errorMessage", "Error loading form options: " + e.getMessage());
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        DAOFactory daoFactory = getDAOFactory(request);
        populateDropdowns(request, daoFactory);

        request.getRequestDispatcher("/addEmployee.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        DAOFactory daoFactory = getDAOFactory(request);
        
        String firstName = request.getParameter("firstName");
        String middleName = request.getParameter("middleName");
        String lastName = request.getParameter("lastName");
        String mainPhone = request.getParameter("mainPhone");
        String homePhone = request.getParameter("homePhone");
        String emergencyPhone = request.getParameter("emergencyPhone");
        String startDateStr = request.getParameter("startDate");
        String empTypeStr = request.getParameter("employeeType");
        String deptIdStr = request.getParameter("departmentId");
        String shiftIdStr = request.getParameter("shiftId");

        // Validate all required fields
        StringBuilder errorLog = new StringBuilder();
        if (isEmpty(firstName)) errorLog.append("First name is required. ");
        if (isEmpty(lastName)) errorLog.append("Last name is required. ");
        if (isEmpty(mainPhone)) errorLog.append("Main phone number is required. ");
        if (isEmpty(emergencyPhone)) errorLog.append("Emergency phone number is required. ");
        if (isEmpty(startDateStr)) errorLog.append("Start date is required. ");
        if (isEmpty(empTypeStr)) errorLog.append("Employee type is required. ");
        if (isEmpty(deptIdStr)) errorLog.append("Department is required. ");
        if (isEmpty(shiftIdStr)) errorLog.append("Work shift is required. ");

        if (errorLog.length() > 0) {
            request.setAttribute("errorMessage", errorLog.toString().trim());
            populateDropdowns(request, daoFactory);
            request.getRequestDispatcher("/addEmployee.jsp").forward(request, response);
            return;
        }

        try {
            int deptId = Integer.parseInt(deptIdStr);
            int shiftId = Integer.parseInt(shiftIdStr);
            LocalDate startDate = LocalDate.parse(startDateStr.trim());
            LocalDateTime activeTimestamp = startDate.atStartOfDay();

            Department department = daoFactory.getDepartmentDAO().find(deptId);
            Shift shift = daoFactory.getShiftDAO().find(shiftId);
            EmployeeType employeeType = EmployeeType.valueOf(empTypeStr.trim());

            // 1. Build the badge description (e.g., "Doe, John M.")
            String middleInitial = (middleName != null && !middleName.trim().isEmpty()) 
                    ? " " + middleName.trim().charAt(0) + "." 
                    : "";
            String badgeDescription = lastName.trim() + ", " + firstName.trim() + middleInitial;

            // 2. Create the Badge and save it to MySQL via BadgeDAO
            Badge newBadge = new Badge(badgeDescription);
            BadgeDAO badgeDAO = daoFactory.getBadgeDAO();
            boolean badgeCreated = badgeDAO.create(newBadge);

            if (!badgeCreated) {
                throw new Exception("Unable to create a new badge record in the database.");
            }

            // 3. Pass the saved Badge into the Employee map
            Map<String, Object> empParams = new HashMap<>();
            empParams.put("id", null);
            empParams.put("badge", newBadge); 
            empParams.put("department", department);
            empParams.put("shift", shift);
            empParams.put("employeetype", employeeType);
            empParams.put("active", activeTimestamp);
            empParams.put("inactive", null);
            empParams.put("firstname", firstName.trim());
            empParams.put("middlename", middleName != null ? middleName.trim() : "");
            empParams.put("lastname", lastName.trim());
            empParams.put("mainphone", mainPhone.trim());
            empParams.put("homephone", homePhone != null ? homePhone.trim() : "");
            empParams.put("emergencyphone", emergencyPhone.trim());
            Employee newEmployee = new Employee(empParams);

            EmployeeDAO employeeDAO = daoFactory.getEmployeeDAO();
            int createdId = employeeDAO.create(newEmployee);

            if (createdId > 0) {
                request.setAttribute("successMessage",
                    "Employee account for " + firstName.trim() + " " + lastName.trim() + " was successfully created!");
            } else {
                request.setAttribute("errorMessage", "Unable to create employee account.");
            }

        } catch (IllegalArgumentException | DateTimeParseException e) {
            request.setAttribute("errorMessage", "Invalid input format: " + e.getMessage());
        } catch (Exception e) {
            request.setAttribute("errorMessage", "DAO Transaction Failure: " + e.getMessage());
        }

        populateDropdowns(request, daoFactory);
        request.getRequestDispatcher("/addEmployee.jsp").forward(request, response);
    }

    private boolean isEmpty(String value) {
        return value == null || value.trim().isEmpty();
    }

    @Override
    public String getServletInfo() {
        return "Handles adding a new employee using TAS DAO classes.";
    }
}
