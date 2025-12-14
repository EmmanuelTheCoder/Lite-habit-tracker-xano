// List habits owned by the authenticated user
query "habits/list" verb=GET {
  api_group = "habits"
  auth = "user"

  input {
    bool include_inactive?
  }

  stack {
    conditional {
      if ($input.include_inactive == 1) {
        db.query habits {
          where = $db.habits.user_id == $auth.id
          sort = {habits.created_at: "desc"}
          return = {type: "list"}
        } as $habits
      }
    
      else {
        db.query habits {
          where = $db.habits.user_id == $auth.id && $db.habits.is_active
          sort = {habits.created_at: "desc"}
          return = {type: "list"}
        } as $habits
      }
    }
  }

  response = $habits
}