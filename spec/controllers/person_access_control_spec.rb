require 'rails_helper'

RELATION_ATTRIBUTES = {
  ActivitiesController => { description: 'Foreign', role: 'Tester', year_from: 2020 },
  AdvancedTrainingsController => { description: 'Foreign', year_from: 2020 },
  ContributionsController => { title: 'Foreign', reference: 'https://example.com', year_from: 2020 },
  EducationsController => { title: 'Foreign', location: 'Bern', year_from: 2020 },
  ProjectsController => { title: 'Foreign', description: 'Foreign', role: 'Tester',
                          technology: 'Ruby', year_from: 2020 }
}.freeze

RELATION_ATTRIBUTES.each do |relation_controller, attributes|
  describe relation_controller do
    let(:own_person) { people(:user) }
    let(:other_person) { people(:bob) }
    let(:model_class) { relation_controller.model_class }
    let(:param_key) { relation_controller.model_identifier }

    def relation(person)
      person.public_send(controller.controller_name)
    end

    context 'as a non-admin' do
      before { sign_in auth_users(:user), scope: :auth_user }

      it 'can not create an entry for another person' do
        expect do
          expect do
            post :create, params: { person_id: other_person, param_key => attributes }
          end.to raise_error(CanCan::AccessDenied)
        end.not_to change(model_class, :count)
      end

      it 'can not destroy an entry of another person' do
        entry = relation(other_person).first

        expect do
          delete :destroy, params: { person_id: other_person, id: entry }
        end.to raise_error(CanCan::AccessDenied)
        expect(model_class).to exist(entry.id)
      end

      it 'can not create an entry for another person through the person_id attribute' do
        expect do
          post :create, params: { person_id: own_person,
                                  param_key => attributes.merge(person_id: other_person.id) }
        end.not_to(change { relation(other_person).count })
        expect(relation(own_person).count).to eq 1
      end

      it 'can not move an own entry to another person' do
        entry = relation(own_person).create!(attributes)

        patch :update, params: { person_id: own_person, id: entry,
                                 param_key => { year_from: 2021, person_id: other_person.id } }

        expect(entry.reload.person).to eq own_person
        expect(entry.year_from).to eq 2021
      end

      it 'can destroy an own entry' do
        entry = relation(own_person).create!(attributes)

        delete :destroy, params: { person_id: own_person, id: entry }

        expect(model_class).not_to exist(entry.id)
      end
    end

    context 'as an editor' do
      before { sign_in auth_users(:editor), scope: :auth_user }

      it 'can create an entry for another person' do
        expect do
          post :create, params: { person_id: other_person, param_key => attributes }
        end.to change { relation(other_person).count }.by(1)
      end

      it 'can destroy an entry of another person' do
        entry = relation(other_person).first

        delete :destroy, params: { person_id: other_person, id: entry }

        expect(model_class).not_to exist(entry.id)
      end
    end
  end
end

describe PeopleController do
  before { sign_in auth_users(:user), scope: :auth_user }

  it 'does not let a non-admin destroy another person' do
    expect do
      delete :destroy, params: { id: people(:bob) }
    end.to raise_error(CanCan::AccessDenied)
    expect(Person).to exist(people(:bob).id)
  end
end

describe People::PeopleSkillsController do
  let(:own_person) { people(:user) }
  let(:other_person) { people(:bob) }
  let(:junit) { skills(:junit) }
  let(:rating) { { level: 3, interest: 3, certificate: false, core_competence: false } }
  let(:changed_skill) do
    { title: 'Hacked', radar: 'hold', portfolio: 'passiv', default_set: false,
      category_id: categories(:ruby).id }
  end

  before { sign_in auth_users(:user), scope: :auth_user }

  it 'can not create a skill rating for another person' do
    expect do
      expect do
        post :create, params: { person_id: other_person,
                                people_skill: rating.merge(skill_id: junit.id) }
      end.to raise_error(CanCan::AccessDenied)
    end.not_to change(PeopleSkill, :count)
  end

  it 'can not create a new skill through the profile of another person' do
    expect do
      expect do
        post :create, params: { person_id: other_person,
                                people_skill: rating.merge(skill_attributes: changed_skill) }
      end.to raise_error(CanCan::AccessDenied)
    end.not_to change(Skill, :count)
  end

  it 'can not destroy a skill rating of another person' do
    entry = people_skills(:bob_rails)

    expect do
      delete :destroy, params: { person_id: other_person, id: entry }
    end.to raise_error(CanCan::AccessDenied)
    expect(PeopleSkill).to exist(entry.id)
  end

  it 'adds an existing skill without modifying it' do
    expect do
      post :create, params: {
        person_id: own_person,
        people_skill: rating.merge(skill_attributes: changed_skill.merge(id: junit.id))
      }
    end.not_to(change { junit.reload.attributes })
    expect(own_person.skills).to include(junit)
  end

  it 'does not modify the skill when updating an own skill rating' do
    entry = people_skills(:user_rails)
    skill = entry.skill

    expect do
      patch :update, params: {
        person_id: own_person, id: entry,
        people_skill: { level: 4, skill_attributes: changed_skill.merge(id: skill.id) }
      }
    end.not_to(change { skill.reload.attributes })
    expect(entry.reload.level).to eq 4
  end

  it 'creates a new skill whose title starts with the id of an existing skill' do
    title = "#{junit.id}D Modelling"

    expect do
      post :create, params: {
        person_id: own_person,
        people_skill: rating.merge(skill_attributes: changed_skill.merge(id: title, title:))
      }
    end.not_to(change { junit.reload.attributes })
    expect(own_person.skills.pluck(:title)).to include(title)
  end
end
