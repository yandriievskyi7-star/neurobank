import {Look} from './components/Person';

/** Внешность героев «Чужого лимонада». Одни и те же цвета во всех частях — героев узнают сразу. */
const SKIN_S = '#F7D2B8';
const SKIN_D = '#E9B994';
const SKIN_I = '#F8DCC6';
const HAIR_S = '#7A3B1E'; // каштановая, с рыжиной
const HAIR_D = '#16120F'; // чёрный
const HAIR_I = '#F2CF6B'; // белобрысый

export const LOOKS: Record<string, Look> = {
  // Соня, 14: жёлтое летнее платье, хвост с мятной резинкой
  sonya14: {
    skin: SKIN_S, hair: HAIR_S, hairStyle: 'bangsPony', top: '#FFCF3F', top2: '#FFFFFF', topStyle: 'dress', sleeves: 'short',
    pants: '#FFCF3F', legs: 'skirt', shoes: '#FFFFFF', iris: '#5B3A22', blush: true, lashes: true, freckles: true, scrunchie: '#3FC1A5',
  },
  // Соня, 24: свитер, распущенные волосы
  sonya24: {
    skin: SKIN_S, hair: HAIR_S, hairStyle: 'long', top: '#E8DCCB', top2: '#D2C2AB', topStyle: 'sweater', sleeves: 'long',
    pants: '#3A4660', legs: 'jeans', shoes: '#F0EEE8', iris: '#5B3A22', lashes: true, earring: true,
  },
  sonyaBride: {
    skin: SKIN_S, hair: HAIR_S, hairStyle: 'long', top: '#FBF8F2', top2: '#EDE4D3', topStyle: 'dress', sleeves: 'none',
    pants: '#FBF8F2', legs: 'gown', shoes: '#FBF8F2', iris: '#5B3A22', lashes: true, earring: true,
  },
  sonyaEvent: {
    skin: SKIN_S, hair: HAIR_S, hairStyle: 'long', top: '#1F6F5C', top2: '#16523F', topStyle: 'dress', sleeves: 'none',
    pants: '#1F6F5C', legs: 'gown', shoes: '#1F6F5C', iris: '#5B3A22', lashes: true, earring: true,
  },
  sonyaKid: {
    skin: SKIN_S, hair: HAIR_S, hairStyle: 'bangsPony', top: '#7FC8F8', top2: '#FFFFFF', topStyle: 'puffer', sleeves: 'long',
    pants: '#34406A', legs: 'jeans', shoes: '#C2410C', iris: '#5B3A22', blush: true, lashes: true, scrunchie: '#3FC1A5',
  },
  // Денис, 14: красная футболка с номером
  den14: {
    skin: SKIN_D, hair: HAIR_D, hairStyle: 'spiky', top: '#E23B3B', top2: '#FFFFFF', topStyle: 'tee', sleeves: 'short', print: 'num',
    pants: '#2B3550', legs: 'shorts', shoes: '#F4F4F4', iris: '#3A2A1E',
  },
  // Денис, 24: костюм
  den24: {
    skin: SKIN_D, hair: HAIR_D, hairStyle: 'quiff', top: '#1E2A44', top2: '#16203A', topStyle: 'suit', sleeves: 'long', tie: '#C2273C',
    pants: '#1E2A44', legs: 'jeans', shoes: '#111217', iris: '#3A2A1E',
  },
  denHome: {
    skin: SKIN_D, hair: HAIR_D, hairStyle: 'quiff', top: '#F4F6FA', top2: '#DCE2EC', topStyle: 'shirt', sleeves: 'rolled',
    pants: '#2A3245', legs: 'jeans', shoes: '#111217', iris: '#3A2A1E',
  },
  denKid: {
    skin: SKIN_D, hair: HAIR_D, hairStyle: 'spiky', top: '#E23B3B', top2: '#FFFFFF', topStyle: 'puffer', sleeves: 'long',
    pants: '#2B3550', legs: 'jeans', shoes: '#222', iris: '#3A2A1E',
  },
  // Илья, 14: голубая футболка с лимоном, очки, веснушки
  ilya14: {
    skin: SKIN_I, hair: HAIR_I, hairStyle: 'messy', top: '#8EC9F5', top2: '#FFFFFF', topStyle: 'tee', sleeves: 'short', print: 'lemon',
    pants: '#5C6B7A', legs: 'shorts', shoes: '#E9E9E9', iris: '#4E7FA8', glasses: true, freckles: true,
  },
  // Илья, 24: фартук баристы
  ilya24: {
    skin: SKIN_I, hair: HAIR_I, hairStyle: 'messy', top: '#FFFFFF', top2: '#2F6B4F', topStyle: 'apron', sleeves: 'rolled',
    pants: '#3B3F4A', legs: 'jeans', shoes: '#2A2A2A', iris: '#4E7FA8', glasses: true, freckles: true, stubble: true,
  },
  ilyaKid: {
    skin: SKIN_I, hair: HAIR_I, hairStyle: 'messy', top: '#5BB3F0', top2: '#FFFFFF', topStyle: 'puffer', sleeves: 'long',
    pants: '#3B4A5A', legs: 'jeans', shoes: '#222', iris: '#4E7FA8', glasses: true, freckles: true, hat: '#4C8BF5',
  },
  pashka: {
    skin: '#EEC09C', hair: '#6B4A2B', hairStyle: 'short', top: '#4B5563', top2: '#1F2937', topStyle: 'puffer', sleeves: 'long',
    pants: '#1F2937', legs: 'jeans', shoes: '#111', iris: '#3A2A1E', hat: '#374151',
  },
  host: {
    skin: '#E8BE9C', hair: '#3A2C24', hairStyle: 'short', top: '#6D28D9', top2: '#4C1D95', topStyle: 'suit', sleeves: 'long', tie: '#FACC15',
    pants: '#1F2937', legs: 'jeans', shoes: '#111', iris: '#3A2A1E', stubble: true,
  },
};
