// Standard user table for authentication and profile info
table user {
  auth = true

  schema {
    // Primary key for the user
    int id
  
    // Full name of the user
    text name filters=trim
  
    // User email address (unique)
    email email filters=trim|lower {
      sensitive = true
    }
  
    // Hashed password (store secure hash)
    password password filters=min:8 {
      sensitive = true
    }
  
    // Indicates whether the user account is active
    bool is_active?=true
  
    // Record creation timestamp
    timestamp created_at?=now
  
    // Record last updated timestamp
    timestamp updated_at?=now
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "btree|unique", field: [{name: "email", op: "asc"}]}
  ]
}