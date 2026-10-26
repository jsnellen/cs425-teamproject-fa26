package edu.jsu.mcis.cs425.teamproject;

import javax.naming.Context;
import javax.naming.InitialContext;
import javax.sql.DataSource;
import java.sql.Connection;

/**
 * <p>A class for useful utility functions.</p>
 * @author JSU
 */
public class AppUtilities {
    
    /**
    * <p>Returns a JDBC connection acquired from the database pool.</p>
    * @return The JDBC connection.
    */
    public static Connection getConnection() {
        
        Connection conn = null;
        
        AppProperties properties = new AppProperties();

        try {

            Context initContext = new InitialContext();
            Context context = (Context) initContext.lookup(properties.getProperty("context"));
            DataSource dbpool = (DataSource) context.lookup(properties.getProperty("dbpool"));
            conn = dbpool.getConnection();

        }
        catch (Exception e) { e.printStackTrace(); }
        
        return conn;
        
    }
    
}
