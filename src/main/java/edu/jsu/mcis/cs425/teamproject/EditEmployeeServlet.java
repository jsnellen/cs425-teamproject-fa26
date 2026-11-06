package edu.jsu.mcis.cs425.teamproject;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.HashMap;
import java.util.Map;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import jakarta.servlet.http.HttpSession;
import edu.jsu.mcis.cs425.teamproject.AppUtilities;
import edu.jsu.mcis.cs425.tas_fa26.dao.DAOFactory;
import edu.jsu.mcis.cs425.tas_fa26.dao.EmployeeDAO;
import edu.jsu.mcis.cs425.tas_fa26.Employee;

@WebServlet(name = "EditEmployeeServlet", urlPatterns = {"/main/EditEmployeeServlet"})
public class EditEmployeeServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        String idStr = request.getParameter("id");
        
        if (idStr != null && !idStr.trim().isEmpty()) {
            Connection conn = null;
            try {
                conn = AppUtilities.getConnection();
                int empId = Integer.parseInt(idStr);

                String empSQL = "SELECT * FROM employee WHERE id = ?";
                Map<String, String> employee = new HashMap<>();
                
                try (PreparedStatement pstmt = conn.prepareStatement(empSQL)) {
                    pstmt.setInt(1, empId);
                    try (ResultSet rs = pstmt.executeQuery()) {
                        if (rs.next()) {
                            employee.put("id", String.valueOf(rs.getInt("id")));
                            employee.put("badgeid", rs.getString("badgeid"));
                            employee.put("firstname", rs.getString("firstname"));
                            employee.put("middlename", rs.getString("middlename"));
                            employee.put("lastname", rs.getString("lastname"));
                            employee.put("mainphone", rs.getString("mainphone"));
                            employee.put("homephone", rs.getString("homephone"));
                            employee.put("emergencyphone", rs.getString("emergencyphone"));
                            employee.put("employeetypeid", String.valueOf(rs.getInt("employeetypeid")));
                            employee.put("departmentid", String.valueOf(rs.getInt("departmentid")));
                            employee.put("shiftid", String.valueOf(rs.getInt("shiftid")));
                            
                            String fullActiveTimestamp = rs.getString("active");
                            if (fullActiveTimestamp != null && fullActiveTimestamp.length() >= 10) {
                                request.setAttribute("employeeStartDateFormatted", fullActiveTimestamp.substring(0, 10));
                            }
                            
                            String inactiveTimestamp = rs.getString("inactive");
                            if (inactiveTimestamp != null) {
                                employee.put("inactive", inactiveTimestamp);
                            } else {
                                employee.put("inactive", null);
                            }
                            
                            request.setAttribute("employee", employee);
                        }
                    }
                }

                if (employee.containsKey("badgeid")) {
                    String statusSQL = "SELECT eventtypeid FROM event WHERE badgeid = ? ORDER BY timestamp DESC LIMIT 1";
                    try (PreparedStatement pstmt = conn.prepareStatement(statusSQL)) {
                        pstmt.setString(1, employee.get("badgeid"));
                        try (ResultSet rs = pstmt.executeQuery()) {
                            if (rs.next()) {
                                request.setAttribute("isClockedIn", rs.getInt("eventtypeid") == 1);
                            } else {
                                request.setAttribute("isClockedIn", false);
                            }
                        }
                    }
                }

                String absentSQL = "SELECT AVG(percentage) as avg_absent FROM absenteeism WHERE employeeid = ?";
                try (PreparedStatement pstmt = conn.prepareStatement(absentSQL)) {
                    pstmt.setInt(1, empId);
                    try (ResultSet rs = pstmt.executeQuery()) {
                        if (rs.next()) {
                            double avg = rs.getDouble("avg_absent");
                            request.setAttribute("lifetimeAbsenteeism", String.format("%.2f", avg));
                        } else {
                            request.setAttribute("lifetimeAbsenteeism", "0.00");
                        }
                    }
                }

            } catch (Exception e) {
                request.setAttribute("errorMessage", "Error fetching data structures: " + e.getMessage());
            } finally {
                if (conn != null) { try { conn.close(); } catch (Exception e) {} }
            }
        }
        
        request.getRequestDispatcher("/editEmployee.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        String idStr = request.getParameter("employeeId");
        String firstName = request.getParameter("firstName");
        String middleName = request.getParameter("middleName");
        String lastName = request.getParameter("lastName");
        String mainPhone = request.getParameter("mainPhone");
        String homePhone = request.getParameter("homePhone");
        String emergencyPhone = request.getParameter("emergencyPhone");
        String startDate = request.getParameter("startDate");
        String empTypeId = request.getParameter("employeeTypeId");
        String deptId = request.getParameter("departmentId");
        String shiftId = request.getParameter("shiftId");
        String status = request.getParameter("status");
        String resetAbsent = request.getParameter("resetAbsenteeism");

        String errorLog = "";
        if (firstName == null || firstName.trim().isEmpty()) errorLog += "First name field cannot be empty. ";
        if (lastName == null || lastName.trim().isEmpty()) errorLog += "Last name field cannot be empty. ";
        if (startDate == null || startDate.trim().isEmpty()) errorLog += "A valid start date must be supplied. ";

        if (!errorLog.isEmpty()) {
            request.setAttribute("errorMessage", errorLog);
            request.getRequestDispatcher("/editEmployee.jsp").forward(request, response);
            return;
        }

        try {
            int empId = Integer.parseInt(idStr);
            
            HttpSession session = request.getSession();
            DAOFactory daoFactory = (DAOFactory) session.getAttribute("daoFactory");
            if (daoFactory == null) {
                daoFactory = new DAOFactory(AppUtilities.getConnection());
                session.setAttribute("daoFactory", daoFactory);
            }

            EmployeeDAO employeeDAO = daoFactory.getEmployeeDAO();
            Employee empRecord = employeeDAO.find(empId);
            
            if (empRecord != null) {
                try {
                    empRecord.setFirstname(firstName);
                    empRecord.setMiddlename(middleName);
                    empRecord.setLastname(lastName);
                    employeeDAO.update(empRecord); 
                    request.setAttribute("successMessage", "Employee account information was successfully updated via DAO mapping.");
                } catch(NoSuchMethodError | Exception e) {
                    try (Connection conn = AppUtilities.getConnection()) {
                        conn.setReadOnly(false);
                        String updateSQL = "UPDATE employee SET firstname=?, middlename=?, lastname=?, mainphone=?, homephone=?, emergencyphone=?, employeetypeid=?, departmentid=?, shiftid=?, active=?, inactive=(CASE WHEN ?='inactive' THEN CURRENT_TIMESTAMP ELSE NULL END) WHERE id=?";
                        try (PreparedStatement pstmt = conn.prepareStatement(updateSQL)) {
                            pstmt.setString(1, firstName); pstmt.setString(2, middleName); pstmt.setString(3, lastName);
                            pstmt.setString(4, mainPhone); pstmt.setString(5, homePhone); pstmt.setString(6, emergencyPhone);
                            pstmt.setInt(7, Integer.parseInt(empTypeId)); pstmt.setInt(8, Integer.parseInt(deptId)); pstmt.setInt(9, Integer.parseInt(shiftId));
                            pstmt.setString(10, startDate + " 00:00:00"); pstmt.setString(11, status); pstmt.setInt(12, empId);
                            pstmt.executeUpdate();
                        }
                    }
                    request.setAttribute("successMessage", "Employee account information was successfully updated.");
                }
            }

            if ("true".equals(resetAbsent)) {
                try (Connection conn = AppUtilities.getConnection()) {
                    conn.setReadOnly(false); 
                    String clearAbsentSQL = "DELETE FROM absenteeism WHERE employeeid = ?";
                    try (PreparedStatement pstmt = conn.prepareStatement(clearAbsentSQL)) {
                        pstmt.setInt(1, empId);
                        pstmt.executeUpdate();
                    }
                }
            }
            
        } catch (Exception e) {
            request.setAttribute("errorMessage", "DAO Transaction Failure: " + e.getMessage());
        }

        doGet(request, response);
    }
}
