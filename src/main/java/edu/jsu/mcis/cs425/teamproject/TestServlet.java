package edu.jsu.mcis.cs425.teamproject;

import java.io.IOException;
import java.io.PrintWriter;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import edu.jsu.mcis.cs425.tas_fa26.*;
import edu.jsu.mcis.cs425.tas_fa26.dao.*;
import jakarta.servlet.ServletContext;
import jakarta.servlet.http.HttpSession;

public class TestServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) {
        
        DAOFactory daoFactory = null;
        
        HttpSession session = request.getSession();

        if (session.getAttribute("daoFactory") == null) {
            System.err.println("*** Creating New DAOFactory Instance ...");
            daoFactory = new DAOFactory(AppUtilities.getConnection());
            session.setAttribute("daoFactory", daoFactory);
        }
        else {
            daoFactory = (DAOFactory) session.getAttribute("daoFactory");
        }

        response.setContentType("application/json");

        try ( PrintWriter out = response.getWriter()) {

            String employeeid = request.getParameter("employeeid");
            System.err.print("Employee ID: " + employeeid);
            Integer id = Integer.valueOf(employeeid);
            
            EmployeeDAO dao = daoFactory.getEmployeeDAO();

            out.println(dao.find(id).toJson());

        }
        catch (Exception e) {
            e.printStackTrace();
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) {
        doGet(request, response);
    }

    @Override
    public String getServletInfo() {
        return "Short description";
    }
    
}
