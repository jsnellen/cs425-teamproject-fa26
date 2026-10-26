package edu.jsu.mcis.cs425.teamproject;

import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

public class ReportServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) {
        
        byte[] pdf = new byte[0];
        
        try {
            
            ReportRunner runner = new ReportRunner();
            
            String report = request.getParameter("report");
            
            if (report != null) {
            
                if (report.equals("badgereport")) {
                    
                    String p1 = request.getParameter("departmentid");
                    Integer departmentid = null;
                    try {
                        departmentid = Integer.valueOf(p1);
                    } catch (NumberFormatException e) {}
                    
                    pdf = runner.getBadgeReportAsPDF(departmentid);
                    
                }
            
            }

            if (pdf.length > 0) {
                
                response.setContentType("application/pdf");
                response.setStatus(HttpServletResponse.SC_OK); // HTTP 200
                response.getOutputStream().write(pdf);
                
            }
            
            else {
                response.setStatus(HttpServletResponse.SC_NOT_FOUND); // HTTP 404
            }
            
        }
        catch (Exception e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR); // HTTP 500
            e.printStackTrace();
        }
        
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) {
        doGet(request, response);
    }

    @Override
    public String getServletInfo() {
        return "Report Servlet";
    }
    
}
