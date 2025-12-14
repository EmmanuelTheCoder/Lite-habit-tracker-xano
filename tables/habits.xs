// Habits linked to users
table habits {
  auth = false

  schema {
    // Primary key
    int id
  
    // Owner user id
    int user_id
  
    // Habit name
    text name filters=trim
  
    // Optional description
    text description? filters=trim
  
    // Category or tag
    text category? filters=trim
  
    // Frequency of the habit
    enum frequency? {
      values = ["daily", "weekly", "monthly"]
    }
  
    // Array of weekday indices (0=Sunday..6=Saturday) for when habit is due
    int[] target_days?
  
    // Whether the habit is active
    bool is_active?=true
  
    // If true, partners can view this habit
    bool is_public?
  
    timestamp created_at?=now
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "btree", field: [{name: "user_id", op: "asc"}]}
    {type: "btree", field: [{name: "is_active", op: "asc"}]}
    {type: "btree", field: [{name: "is_public", op: "asc"}]}
  ]
}