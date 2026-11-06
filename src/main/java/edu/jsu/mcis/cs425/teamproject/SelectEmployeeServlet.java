package edu.jsu.mcis.cs425.teamproject;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@WebServlet(name = "SelectEmployeeServlet", urlPatterns = {"/main/SelectEmployeeServlet"})
public class SelectEmployeeServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        
        List<Map<String, String>> employeeList = new ArrayList<>();
        Connection conn = null;
        
        try {
            conn = AppUtilities.getConnection();
            String sql = "SELECT id, firstname, lastname FROM employee ORDER BY lastname, firstname";
            
            try (PreparedStatement pstmt = conn.prepareStatement(sql);
                 ResultSet rs = pstmt.executeQuery()) {
                
                while (rs.next()) {
                    Map<String, String> emp = new HashMap<>();
                    emp.put("id", String.valueOf(rs.getInt("id")));
                    emp.put("name", rs.getString("lastname") + ", " + rs.getString("firstname"));
                    employeeList.add(emp);
                }
            }
            request.setAttribute("employeeList", employeeList);
            
        } catch (Exception e) {
            request.setAttribute("errorMessage", "Error loading employee roster: " + e.getMessage());
        } finally {
            if (conn != null) { try { conn.close(); } catch (Exception e) {} }
        }
        
        request.getRequestDispatcher("/selectEmployee.jsp").forward(request, response);
    }
}
