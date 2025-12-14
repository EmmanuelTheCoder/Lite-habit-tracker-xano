// Daily logs for habit completion
table habit_logs {
  auth = false

  schema {
    // Primary key
    int id
  
    // Referenced habit
    int habit_id {
      table = "habits"
    }
  
    // User who logged the habit
    int user_id {
      table = ""
    }
  
    // Date of the log (YYYY-MM-DD)
    date log_date
  
    // Was the habit completed on this date
    bool completed?
  
    // Optional notes about the log
    text? notes filters=trim
  
    // Optional mood associated with log
    enum? mood {
      values = ["very_happy", "happy", "neutral", "sad", "very_sad"]
    }
  
    timestamp created_at?=now
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {
      type : "btree"
      field: [{name: "habit_id", op: "asc"}, {name: "user_id", op: "asc"}]
    }
    {
      type : "btree|unique"
      field: [{name: "habit_id"}, {name: "log_date"}]
    }
  ]
}